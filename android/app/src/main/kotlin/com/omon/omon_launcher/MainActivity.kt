package com.omon.omon_launcher

import android.annotation.SuppressLint
import android.app.ActivityManager
import android.app.WallpaperColors
import android.app.WallpaperManager
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ApplicationInfo
import android.content.pm.LauncherApps
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.AdaptiveIconDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.os.UserManager
import android.provider.AlarmClock
import android.provider.CalendarContract
import android.provider.Settings
import android.util.LruCache
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.FlutterActivityLaunchConfigs.BackgroundMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.omon.launcher/native"
        private const val PREFS_NAME = "omon_launcher_prefs"
        private const val KEY_STATE_JSON = "launcher_state_json"
        private const val ICON_SIZE_PX = 120
        private const val DEFAULT_PIXEL_GRID_SIZE = 20
        private const val ICON_CACHE_DIR_NAME = "app_icons_v3"
        private const val STYLE_PIXEL_MONO = "pixelMono"
        private const val STYLE_PIXEL_COLOR = "pixelColor"
        private const val STYLE_ORIGINAL = "original"
        private const val SOLID_ICON_BG = 0xFF0D0D0D.toInt()
        private val ALL_ICON_STYLES = arrayOf(STYLE_PIXEL_MONO, STYLE_PIXEL_COLOR, STYLE_ORIGINAL)
        private val ALL_GRID_SIZES = intArrayOf(16, 20, 24)
    }

    private var methodChannel: MethodChannel? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val ioExecutor = Executors.newFixedThreadPool(2)
    // Hard 2 MiB in-memory icon cache ceiling (pixel-art PNGs are typically <1.5 KB each).
    private val iconMemoryCache = object : LruCache<String, ByteArray>(2 * 1024 * 1024) {
        override fun sizeOf(key: String, value: ByteArray): Int = value.size
    }
    private val packageVersionCache = ConcurrentHashMap<String, Long>()
    private var packageReceiver: BroadcastReceiver? = null
    private var wallpaperColorsListener: WallpaperManager.OnColorsChangedListener? = null
    private var iconCacheDir: File? = null

    override fun getBackgroundMode(): BackgroundMode = BackgroundMode.transparent

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WALLPAPER)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.setDecorFitsSystemWindows(false)
        }
        registerPackageReceiver()
        registerWallpaperListener()
        ioExecutor.execute { cleanupLegacyIconCaches() }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                handleMethodCall(call, result)
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (Intent.ACTION_MAIN == intent.action && intent.hasCategory(Intent.CATEGORY_HOME)) {
            mainHandler.post {
                methodChannel?.invokeMethod("onHomePressed", null)
            }
        }
    }

    override fun onResume() {
        super.onResume()
        mainHandler.post {
            methodChannel?.invokeMethod("onLauncherResumed", null)
        }
    }

    override fun onDestroy() {
        unregisterPackageReceiver()
        unregisterWallpaperListener()
        ioExecutor.shutdownNow()
        super.onDestroy()
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getInstalledApps" -> {
                ioExecutor.execute {
                    try {
                        val apps = queryLaunchableApps()
                        mainHandler.post { result.success(apps) }
                    } catch (e: Exception) {
                        mainHandler.post { result.error("APPS_ERROR", e.message, null) }
                    }
                }
            }

            "getAppIcons" -> {
                val packages = call.argument<List<String>>("packages") ?: emptyList()
                val style = normalizeIconStyle(call.argument<String>("style"))
                val gridSize = normalizeGridSize(call.argument<Int>("gridSize"))
                ioExecutor.execute {
                    val icons = HashMap<String, ByteArray>(packages.size)
                    for (pkg in packages) {
                        val bytes = loadIconBytes(pkg, style, gridSize)
                        if (bytes != null) {
                            icons[pkg] = bytes
                        }
                    }
                    mainHandler.post { result.success(icons) }
                }
            }

            "launchApp" -> {
                val packageName = call.argument<String>("packageName")
                val activityName = call.argument<String>("activityName")
                if (packageName.isNullOrBlank()) {
                    result.success(false)
                    return
                }
                result.success(launchTargetApp(packageName, activityName))
            }

            "openAppInfo" -> {
                val packageName = call.argument<String>("packageName")
                if (!packageName.isNullOrBlank()) {
                    openAppDetails(packageName)
                }
                result.success(true)
            }

            "uninstallApp" -> {
                val packageName = call.argument<String>("packageName")
                if (!packageName.isNullOrBlank()) {
                    requestUninstall(packageName)
                }
                result.success(true)
            }

            "openWallpaperPicker" -> {
                openWallpaperChooser()
                result.success(true)
            }

            "openHomeSettings" -> {
                openDefaultHomeSettings()
                result.success(true)
            }

            "isDefaultLauncher" -> {
                ioExecutor.execute {
                    val isDefault = checkIsDefaultLauncher()
                    mainHandler.post { result.success(isDefault) }
                }
            }

            "expandNotifications" -> {
                result.success(expandStatusBarPanel())
            }

            "openClockApp" -> {
                result.success(openClock())
            }

            "openCalendarApp" -> {
                result.success(openCalendar())
            }

            "getSystemInfo" -> {
                ioExecutor.execute {
                    val info = collectSystemInfo()
                    mainHandler.post { result.success(info) }
                }
            }

            "loadPrefs" -> {
                ioExecutor.execute {
                    val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    val value = prefs.getString(KEY_STATE_JSON, null)
                    mainHandler.post { result.success(value) }
                }
            }

            "savePrefs" -> {
                val json = call.argument<String>("json") ?: "{}"
                ioExecutor.execute {
                    val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    prefs.edit().putString(KEY_STATE_JSON, json).apply()
                    mainHandler.post { result.success(true) }
                }
            }

            else -> result.notImplemented()
        }
    }

    private fun getOrCreateIconCacheDir(): File {
        iconCacheDir?.let { return it }
        val dir = File(cacheDir, ICON_CACHE_DIR_NAME)
        if (!dir.exists()) {
            dir.mkdirs()
        }
        iconCacheDir = dir
        return dir
    }

    private fun cleanupLegacyIconCaches() {
        for (legacyName in arrayOf("app_icons", "app_icons_v2")) {
            val legacyDir = File(cacheDir, legacyName)
            if (legacyDir.exists()) {
                try {
                    legacyDir.deleteRecursively()
                } catch (_: Exception) {
                }
            }
        }
    }

    private fun normalizeIconStyle(raw: String?): String {
        return when (raw) {
            STYLE_PIXEL_COLOR -> STYLE_PIXEL_COLOR
            STYLE_ORIGINAL -> STYLE_ORIGINAL
            else -> STYLE_PIXEL_MONO
        }
    }

    private fun normalizeGridSize(raw: Int?): Int {
        return when (raw) {
            16 -> 16
            24 -> 24
            else -> DEFAULT_PIXEL_GRID_SIZE
        }
    }

    private fun queryLaunchableApps(): List<Map<String, Any>> {
        val pm = packageManager
        val resultList = ArrayList<Map<String, Any>>()
        val seenPackages = HashSet<String>()
        val selfPackage = packageName

        val launcherApps = getSystemService(Context.LAUNCHER_APPS_SERVICE) as? LauncherApps
        val userManager = getSystemService(Context.USER_SERVICE) as? UserManager

        if (launcherApps != null && userManager != null) {
            val profiles = userManager.userProfiles
            val primaryProfile = profiles.firstOrNull()
            if (primaryProfile != null) {
                val activities = launcherApps.getActivityList(null, primaryProfile)
                for (info in activities) {
                    val pkg = info.applicationInfo.packageName
                    if (pkg == selfPackage || !seenPackages.add(pkg)) continue
                    val label = info.label?.toString()?.trim().orEmpty().ifEmpty { pkg }
                    val isSystem = (info.applicationInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0
                    resultList.add(
                        mapOf(
                            "packageName" to pkg,
                            "activityName" to info.componentName.className,
                            "label" to label,
                            "isSystemApp" to isSystem,
                            "isAdaptiveIcon" to true,
                            "firstInstallTime" to info.firstInstallTime
                        )
                    )
                }
            }
        }

        if (resultList.isEmpty()) {
            val intent = Intent(Intent.ACTION_MAIN, null).apply {
                addCategory(Intent.CATEGORY_LAUNCHER)
            }
            val activities = pm.queryIntentActivities(intent, 0)
            for (resolve in activities) {
                val activityInfo = resolve.activityInfo ?: continue
                val pkg = activityInfo.packageName
                if (pkg == selfPackage || !seenPackages.add(pkg)) continue
                val label = resolve.loadLabel(pm)?.toString()?.trim().orEmpty().ifEmpty { pkg }
                val isSystem = (activityInfo.applicationInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0
                resultList.add(
                    mapOf(
                        "packageName" to pkg,
                        "activityName" to activityInfo.name,
                        "label" to label,
                        "isSystemApp" to isSystem,
                        "isAdaptiveIcon" to false,
                        "firstInstallTime" to 0L
                    )
                )
            }
        }

        resultList.sortWith(compareBy(String.CASE_INSENSITIVE_ORDER) { it["label"] as String })
        return resultList
    }

    private fun resolveVersionStamp(packageName: String): Long {
        packageVersionCache[packageName]?.let { return it }
        val stamp = try {
            packageManager.getPackageInfo(packageName, 0).lastUpdateTime
        } catch (_: Exception) {
            0L
        }
        packageVersionCache[packageName] = stamp
        return stamp
    }

    private fun loadIconBytes(packageName: String, style: String, gridSize: Int): ByteArray? {
        val memKey = "${packageName}_${style}_$gridSize"
        iconMemoryCache.get(memKey)?.let { return it }

        val dir = getOrCreateIconCacheDir()
        val versionStamp = resolveVersionStamp(packageName)
        val cacheFile = File(dir, "${packageName}_${versionStamp}_${style}_$gridSize.png")
        if (cacheFile.exists() && cacheFile.length() > 0) {
            try {
                val bytes = cacheFile.readBytes()
                iconMemoryCache.put(memKey, bytes)
                return bytes
            } catch (_: Exception) {
                // Fall through and regenerate icon bytes.
            }
        }

        val drawable: Drawable = try {
            packageManager.getApplicationIcon(packageName)
        } catch (_: Exception) {
            return null
        }

        val bitmap = renderStyledIcon(drawable, style, gridSize)
        val out = ByteArrayOutputStream(8192)
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
        val bytes = out.toByteArray()
        bitmap.recycle()

        try {
            cacheFile.writeBytes(bytes)
        } catch (_: Exception) {
            // Disk cache failure is non-fatal.
        }
        iconMemoryCache.put(memKey, bytes)
        return bytes
    }

    /**
     * Renders an app drawable onto a full-bleed 90-degree sharp square [ICON_SIZE_PX] bitmap
     * and applies clean, flat-friendly pixel-art quantization without noisy checkerboard dithering.
     */
    private fun renderStyledIcon(drawable: Drawable, style: String, gridSize: Int): Bitmap {
        val fullSquare = renderFullBleedSquare(drawable, ICON_SIZE_PX)
        if (style == STYLE_ORIGINAL) {
            return fullSquare
        }

        val tiny = Bitmap.createScaledBitmap(fullSquare, gridSize, gridSize, true)
        fullSquare.recycle()

        val pixelCount = gridSize * gridSize
        val pixels = IntArray(pixelCount)
        tiny.getPixels(pixels, 0, gridSize, 0, 0, gridSize, gridSize)

        if (style == STYLE_PIXEL_COLOR) {
            // Clean 4-level/channel retro color palette without dot-grid noise on flat fills.
            for (i in 0 until pixelCount) {
                val argb = pixels[i]
                val r = (argb ushr 16) and 0xFF
                val g = (argb ushr 8) and 0xFF
                val b = argb and 0xFF
                val qr = ((r + 42) / 85).coerceIn(0, 3) * 85
                val qg = ((g + 42) / 85).coerceIn(0, 3) * 85
                val qb = ((b + 42) / 85).coerceIn(0, 3) * 85
                pixels[i] = (0xFF shl 24) or (qr shl 16) or (qg shl 8) or qb
            }
        } else {
            // Crisp 4-tone brutalist monochrome mapping (pure solid fills, zero checkerboard static).
            for (i in 0 until pixelCount) {
                val argb = pixels[i]
                val r = (argb ushr 16) and 0xFF
                val g = (argb ushr 8) and 0xFF
                val b = argb and 0xFF
                val lum = 0.299f * r + 0.587f * g + 0.114f * b
                pixels[i] = when {
                    lum < 58f -> 0xFF000000.toInt()
                    lum < 126f -> 0xFF4D4D4D.toInt()
                    lum < 204f -> 0xFFB0B0B0.toInt()
                    else -> 0xFFFFFFFF.toInt()
                }
            }
        }

        tiny.setPixels(pixels, 0, gridSize, 0, 0, gridSize, gridSize)
        val upscaled = Bitmap.createScaledBitmap(tiny, ICON_SIZE_PX, ICON_SIZE_PX, false)
        tiny.recycle()
        return upscaled
    }

    private fun renderFullBleedSquare(drawable: Drawable, sizePx: Int): Bitmap {
        val bitmap = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.drawColor(SOLID_ICON_BG)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && drawable is AdaptiveIconDrawable) {
            drawable.background?.let { bg ->
                bg.setBounds(0, 0, sizePx, sizePx)
                bg.draw(canvas)
            }
            drawable.foreground?.let { fg ->
                // 1.18x keeps foreground bold while preventing logos from clipping the sharp frame.
                val scaledSize = (sizePx * 1.18f).toInt()
                val offset = (sizePx - scaledSize) / 2
                fg.setBounds(offset, offset, offset + scaledSize, offset + scaledSize)
                fg.draw(canvas)
            }
        } else {
            drawable.setBounds(0, 0, sizePx, sizePx)
            drawable.draw(canvas)
        }
        return bitmap
    }

    private fun launchTargetApp(packageName: String, activityName: String?): Boolean {
        try {
            if (!activityName.isNullOrBlank()) {
                val launcherApps = getSystemService(Context.LAUNCHER_APPS_SERVICE) as? LauncherApps
                val userManager = getSystemService(Context.USER_SERVICE) as? UserManager
                val profile = userManager?.userProfiles?.firstOrNull()
                if (launcherApps != null && profile != null) {
                    launcherApps.startMainActivity(
                        ComponentName(packageName, activityName),
                        profile,
                        null,
                        null
                    )
                    return true
                }
            }
        } catch (_: Exception) {
            // Fall through to PackageManager launch intent.
        }

        return try {
            val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
            if (launchIntent != null) {
                launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(launchIntent)
                true
            } else {
                false
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun openAppDetails(packageName: String) {
        try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", packageName, null)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        } catch (_: Exception) {
        }
    }

    private fun requestUninstall(packageName: String) {
        try {
            val intent = Intent(Intent.ACTION_DELETE).apply {
                data = Uri.parse("package:$packageName")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        } catch (_: Exception) {
        }
    }

    private fun openWallpaperChooser() {
        try {
            val intent = Intent(Intent.ACTION_SET_WALLPAPER)
            startActivity(Intent.createChooser(intent, null))
        } catch (_: Exception) {
        }
    }

    private fun openDefaultHomeSettings() {
        try {
            startActivity(Intent(Settings.ACTION_HOME_SETTINGS))
        } catch (_: ActivityNotFoundException) {
            try {
                startActivity(Intent(Settings.ACTION_SETTINGS))
            } catch (_: Exception) {
            }
        }
    }

    private fun checkIsDefaultLauncher(): Boolean {
        val intent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
        }
        val resolveInfo = packageManager.resolveActivity(intent, PackageManager.MATCH_DEFAULT_ONLY)
        return resolveInfo?.activityInfo?.packageName == packageName
    }

    @SuppressLint("WrongConstant", "PrivateApi")
    private fun expandStatusBarPanel(): Boolean {
        return try {
            val statusBarService = getSystemService("statusbar") ?: return false
            val statusBarManager = Class.forName("android.app.StatusBarManager")
            val expand = statusBarManager.getMethod("expandNotificationsPanel")
            expand.invoke(statusBarService)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openClock(): Boolean {
        val intents = listOf(
            Intent(AlarmClock.ACTION_SHOW_ALARMS),
            Intent(AlarmClock.ACTION_SHOW_TIMERS)
        )
        for (intent in intents) {
            try {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
                return true
            } catch (_: Exception) {
            }
        }
        return false
    }

    private fun openCalendar(): Boolean {
        return try {
            val builder = CalendarContract.CONTENT_URI.buildUpon().appendPath("time")
            val intent = Intent(Intent.ACTION_VIEW, builder.build()).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            try {
                val intent = Intent(Intent.ACTION_MAIN).apply {
                    addCategory(Intent.CATEGORY_APP_CALENDAR)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
                true
            } catch (_: Exception) {
                false
            }
        }
    }

    private fun collectSystemInfo(): Map<String, Any?> {
        val batteryManager = getSystemService(Context.BATTERY_SERVICE) as? BatteryManager
        val batteryLevel = batteryManager?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) ?: -1
        val batteryStatusIntent = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val status = batteryStatusIntent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        val isCharging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
            status == BatteryManager.BATTERY_STATUS_FULL

        var accentColor: Int? = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                accentColor = getColor(android.R.color.system_accent1_500)
            } catch (_: Exception) {
            }
        }

        var supportsDarkText = false
        try {
            val wm = WallpaperManager.getInstance(this)
            val colors = wm.getWallpaperColors(WallpaperManager.FLAG_SYSTEM)
            if (colors != null) {
                if (accentColor == null) {
                    accentColor = colors.primaryColor.toArgb()
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    supportsDarkText = (colors.colorHints and WallpaperColors.HINT_SUPPORTS_DARK_TEXT) != 0
                }
            }
        } catch (_: Exception) {
        }

        return mapOf(
            "batteryLevel" to batteryLevel,
            "isCharging" to isCharging,
            "accentColor" to accentColor,
            "wallpaperSupportsDarkText" to supportsDarkText,
            "isDefaultLauncher" to checkIsDefaultLauncher(),
            "ramFreeMb" to readFreeRamMb(),
            "storageFreeGb" to readFreeStorageGb()
        )
    }

    private fun readFreeRamMb(): Int {
        return try {
            val am = getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager ?: return -1
            val memInfo = ActivityManager.MemoryInfo()
            am.getMemoryInfo(memInfo)
            (memInfo.availMem / (1024L * 1024L)).toInt()
        } catch (_: Exception) {
            -1
        }
    }

    private fun readFreeStorageGb(): Double {
        return try {
            val stat = StatFs(Environment.getDataDirectory().path)
            val bytes = stat.availableBlocksLong * stat.blockSizeLong
            bytes / (1024.0 * 1024.0 * 1024.0)
        } catch (_: Exception) {
            -1.0
        }
    }

    private fun registerPackageReceiver() {
        if (packageReceiver != null) return
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_PACKAGE_ADDED)
            addAction(Intent.ACTION_PACKAGE_REMOVED)
            addAction(Intent.ACTION_PACKAGE_REPLACED)
            addAction(Intent.ACTION_PACKAGE_CHANGED)
            addDataScheme("package")
        }
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                val pkg = intent?.data?.schemeSpecificPart
                if (pkg != null) {
                    for (style in ALL_ICON_STYLES) {
                        for (grid in ALL_GRID_SIZES) {
                            iconMemoryCache.remove("${pkg}_${style}_$grid")
                        }
                    }
                    packageVersionCache.remove(pkg)
                }
                mainHandler.post {
                    methodChannel?.invokeMethod("onAppsChanged", null)
                }
            }
        }
        packageReceiver = receiver
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(receiver, filter, Context.RECEIVER_EXPORTED)
        } else {
            registerReceiver(receiver, filter)
        }
    }

    private fun unregisterPackageReceiver() {
        packageReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (_: Exception) {
            }
        }
        packageReceiver = null
    }

    private fun registerWallpaperListener() {
        try {
            val wm = WallpaperManager.getInstance(this)
            val listener = WallpaperManager.OnColorsChangedListener { _, _ ->
                mainHandler.post {
                    methodChannel?.invokeMethod("onWallpaperColorsChanged", null)
                }
            }
            wallpaperColorsListener = listener
            wm.addOnColorsChangedListener(listener, mainHandler)
        } catch (_: Exception) {
        }
    }

    private fun unregisterWallpaperListener() {
        wallpaperColorsListener?.let {
            try {
                WallpaperManager.getInstance(this).removeOnColorsChangedListener(it)
            } catch (_: Exception) {
            }
        }
        wallpaperColorsListener = null
    }
}
