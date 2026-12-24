package me.efesser.flauncher;

import android.content.Context;
import android.content.pm.ApplicationInfo;
import android.content.pm.IPackageStatsObserver;
import android.content.pm.PackageManager;
import android.content.pm.PackageStats;
import android.os.Build;
import android.os.Environment;
import android.os.Handler;
import android.os.Looper;
import android.os.StatFs;
import android.text.format.Formatter;

import io.flutter.plugin.common.MethodChannel;

import java.io.Serializable;
import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

/** What fills the storage that apps are installed on. Sizes are written the way the TV's own settings write them. */
final class StorageUse
{
    private static final int LARGEST_COUNT = 20;

    private record AppSize(ApplicationInfo app, long bytes) { }

    static String free(Context context) {
        return Formatter.formatShortFileSize(context, new StatFs(Environment.getDataDirectory().getPath()).getAvailableBytes());
    }

    /** Measuring every app takes a few seconds on a TV, so it happens off the main thread. */
    static void read(Context context, MethodChannel.Result result) {
        new Thread(() -> {
            Map<String, Serializable> use = read(context);
            new Handler(Looper.getMainLooper()).post(() -> result.success(use));
        }).start();
    }

    private static Map<String, Serializable> read(Context context) {
        StatFs storage = new StatFs(Environment.getDataDirectory().getPath());
        long free = storage.getAvailableBytes(), used = storage.getTotalBytes() - free;
        List<AppSize> sizes = appSizes(context.getPackageManager());

        long apps = 0;
        for (AppSize size : sizes) {
            apps += size.bytes;
        }
        apps = Math.min(apps, used);

        ArrayList<HashMap<String, String>> largest = new ArrayList<>();
        Collections.sort(sizes, (a, b) -> Long.compare(b.bytes, a.bytes));
        for (AppSize size : sizes.subList(0, Math.min(LARGEST_COUNT, sizes.size()))) {
            HashMap<String, String> app = new HashMap<>();
            app.put("packageName", size.app.packageName);
            app.put("name", size.app.loadLabel(context.getPackageManager()).toString());
            app.put("size", Formatter.formatShortFileSize(context, size.bytes));
            largest.add(app);
        }

        Map<String, Serializable> use = new HashMap<>();
        use.put("apps", part(context, apps));
        use.put("other", part(context, used - apps));
        use.put("free", part(context, free));
        use.put("largest", largest);
        return use;
    }

    private static HashMap<String, Serializable> part(Context context, long bytes) {
        HashMap<String, Serializable> part = new HashMap<>();
        part.put("bytes", bytes);
        part.put("size", Formatter.formatShortFileSize(context, bytes));
        return part;
    }

    /**
     * Android 8 and up only tell an app its own size, unless it is given access to usage data by hand, so
     * there the list is empty.
     */
    private static List<AppSize> appSizes(PackageManager packageManager) {
        List<AppSize> sizes = new ArrayList<>();
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            return sizes;
        }

        List<ApplicationInfo> apps = packageManager.getInstalledApplications(0);
        CountDownLatch pending = new CountDownLatch(apps.size());
        try {
            //noinspection JavaReflectionMemberAccess
            Method getSize = PackageManager.class.getMethod(
                    "getPackageSizeInfo", String.class, IPackageStatsObserver.class);
            for (ApplicationInfo app : apps) {
                getSize.invoke(packageManager, app.packageName, new IPackageStatsObserver.Stub() {
                    @Override
                    public void onGetStatsCompleted(PackageStats stats, boolean succeeded) {
                        if (succeeded) {
                            synchronized (sizes) {
                                sizes.add(new AppSize(app, bytes(app, stats)));
                            }
                        }
                        pending.countDown();
                    }
                });
            }
            pending.await(20, TimeUnit.SECONDS);
        } catch (ReflectiveOperationException | InterruptedException ignored) { }

        synchronized (sizes) {
            return new ArrayList<>(sizes);
        }
    }

    private static long bytes(ApplicationInfo app, PackageStats stats) {
        long bytes = stats.dataSize + stats.cacheSize + stats.externalCodeSize + stats.externalDataSize
                + stats.externalCacheSize + stats.externalMediaSize + stats.externalObbSize;
        // An app that came with the TV sits on the system partition until it is updated
        return app.sourceDir.startsWith("/data/") ? bytes + stats.codeSize : bytes;
    }
}
