package com.omon.omon_launcher

import android.annotation.SuppressLint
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
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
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
        private const val ICON_SIZE_PX = 112
    }

    private var methodChannel: MethodChannel? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val ioExecutor = Executors.newFixedThreadPool(3)
    private val iconMemoryCache = LruCache<String, ByteArray>(256)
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
                ioExecutor.execute {
                    val icons = HashMap<String, ByteArray>(packages.size)
                    for (pkg in packages) {
                        val bytes = loadIconBytes(pkg)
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
        val dir = File(cacheDir, "app_icons_$ICON_SIZE_PX")
        if (!dir.exists()) {
            dir.mkdirs()
        }
        iconCacheDir = dir
        return dir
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

    private fun loadIconBytes(packageName: String): ByteArray? {
        iconMemoryCache.get(packageName)?.let { return it }

        val dir = getOrCreateIconCacheDir()
        val versionStamp = resolveVersionStamp(packageName)
        val cacheFile = File(dir, "${packageName}_$versionStamp.png")
        if (cacheFile.exists() && cacheFile.length() > 0) {
            try {
                val bytes = cacheFile.readBytes()
                iconMemoryCache.put(packageName, bytes)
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

        val originalBitmap = (drawable as? BitmapDrawable)?.bitmap
        val bitmap = drawableToBitmap(drawable, ICON_SIZE_PX)
        val out = ByteArrayOutputStream(8192)
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
        val bytes = out.toByteArray()
        if (bitmap !== originalBitmap) {
            bitmap.recycle()
        }

        try {
            cacheFile.writeBytes(bytes)
        } catch (_: Exception) {
            // Disk cache failure is non-fatal.
        }
        iconMemoryCache.put(packageName, bytes)
        return bytes
    }

    private fun drawableToBitmap(drawable: Drawable, sizePx: Int): Bitmap {
        if (drawable is BitmapDrawable && drawable.bitmap != null) {
            val bmp = drawable.bitmap
            if (bmp.width == sizePx && bmp.height == sizePx) {
                return bmp
            }
            return Bitmap.createScaledBitmap(bmp, sizePx, sizePx, true)
        }
        val bitmap = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, sizePx, sizePx)
        drawable.draw(canvas)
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
            "isDefaultLauncher" to checkIsDefaultLauncher()
        )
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
                    iconMemoryCache.remove(pkg)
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
