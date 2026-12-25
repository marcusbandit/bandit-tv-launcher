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

import io.flutter.plugin.common.EventChannel;

import java.io.Serializable;
import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

/**
 * What fills the storage that apps are installed on. Measuring every app can take a TV many seconds, so what
 * is known is sent along the way: first the free space, then the installed apps, last the ones that came with
 * the TV. Sizes are written the way the TV's own settings write them.
 */
public class StorageEventStreamHandler implements EventChannel.StreamHandler
{
    private static final int LARGEST_COUNT = 20;

    private record AppSize(ApplicationInfo app, long bytes) { }

    private final Context _context;
    private final Handler _mainThread = new Handler(Looper.getMainLooper());
    private Thread _measuring;

    StorageEventStreamHandler(Context context) {
        _context = context;
    }

    static String free(Context context) {
        return Formatter.formatShortFileSize(context, storage().getAvailableBytes());
    }

    private static StatFs storage() {
        return new StatFs(Environment.getDataDirectory().getPath());
    }

    @Override
    public void onListen(Object arguments, EventChannel.EventSink events) {
        onCancel(null);
        _measuring = new Thread(() -> measure(events));
        _measuring.start();
    }

    @Override
    public void onCancel(Object arguments) {
        if (_measuring != null) {
            _measuring.interrupt();
            _measuring = null;
        }
    }

    private void measure(EventChannel.EventSink events) {
        Thread thread = Thread.currentThread();
        send(thread, events, null);

        List<AppSize> sizes = new ArrayList<>();
        // Android 8 and up only tell an app its own size, unless it is given access to usage data by hand
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            List<ApplicationInfo> installed = new ArrayList<>(), builtIn = new ArrayList<>();
            for (ApplicationInfo app : _context.getPackageManager().getInstalledApplications(0)) {
                // On a USB drive that is used as internal storage, so it takes nothing from this one
                if (app.sourceDir.startsWith("/mnt/expand/")) {
                    continue;
                }
                (isInstalled(app) ? installed : builtIn).add(app);
            }

            try {
                addSizes(installed, sizes);
                send(thread, events, sizes);
                addSizes(builtIn, sizes);
            } catch (InterruptedException ignored) {
                return;
            } catch (ReflectiveOperationException ignored) { }
        }
        send(thread, events, sizes);
        post(thread, events::endOfStream);
    }

    /** Leaves out what belongs to a measurement that was cancelled. */
    private void post(Thread thread, Runnable runnable) {
        _mainThread.post(() -> {
            if (thread == _measuring) {
                runnable.run();
            }
        });
    }

    private void send(Thread thread, EventChannel.EventSink events, List<AppSize> sizes) {
        StatFs storage = storage();
        long free = storage.getAvailableBytes(), used = storage.getTotalBytes() - free;

        HashMap<String, Serializable> use = new HashMap<>();
        use.put("used", part(used));
        use.put("free", part(free));

        if (sizes != null) {
            long apps = 0;
            for (AppSize size : sizes) {
                apps += size.bytes;
            }
            apps = Math.min(apps, used);
            if (apps > 0) {
                use.put("apps", part(apps));
                use.put("other", part(used - apps));
            }
            use.put("largest", largest(sizes));
        }
        post(thread, () -> events.success(use));
    }

    private ArrayList<HashMap<String, String>> largest(List<AppSize> sizes) {
        List<AppSize> sorted = new ArrayList<>(sizes);
        Collections.sort(sorted, (a, b) -> Long.compare(b.bytes, a.bytes));

        ArrayList<HashMap<String, String>> largest = new ArrayList<>();
        for (AppSize size : sorted.subList(0, Math.min(LARGEST_COUNT, sorted.size()))) {
            HashMap<String, String> app = new HashMap<>();
            app.put("packageName", size.app.packageName);
            app.put("name", size.app.loadLabel(_context.getPackageManager()).toString());
            app.put("size", Formatter.formatShortFileSize(_context, size.bytes));
            largest.add(app);
        }
        return largest;
    }

    private HashMap<String, Serializable> part(long bytes) {
        HashMap<String, Serializable> part = new HashMap<>();
        part.put("bytes", bytes);
        part.put("size", Formatter.formatShortFileSize(_context, bytes));
        return part;
    }

    /** One app at a time, as the system does it anyway, so a cancelled measurement leaves no queue behind. */
    private void addSizes(List<ApplicationInfo> apps, List<AppSize> sizes)
            throws ReflectiveOperationException, InterruptedException {
        PackageManager packageManager = _context.getPackageManager();
        //noinspection JavaReflectionMemberAccess
        Method getSize = PackageManager.class.getMethod(
                "getPackageSizeInfo", String.class, IPackageStatsObserver.class);

        for (ApplicationInfo app : apps) {
            CountDownLatch measured = new CountDownLatch(1);
            PackageStats[] result = new PackageStats[1];
            getSize.invoke(packageManager, app.packageName, new IPackageStatsObserver.Stub() {
                @Override
                public void onGetStatsCompleted(PackageStats stats, boolean succeeded) {
                    result[0] = succeeded ? stats : null;
                    measured.countDown();
                }
            });
            if (measured.await(30, TimeUnit.SECONDS) && result[0] != null) {
                sizes.add(new AppSize(app, bytes(app, result[0])));
            }
        }
    }

    /** An app that came with the TV sits on the system partition until it is updated. */
    private static boolean isInstalled(ApplicationInfo app) {
        return app.sourceDir.startsWith("/data/");
    }

    private static long bytes(ApplicationInfo app, PackageStats stats) {
        long bytes = stats.dataSize + stats.cacheSize + stats.externalCodeSize + stats.externalDataSize
                + stats.externalCacheSize + stats.externalMediaSize + stats.externalObbSize;
        return isInstalled(app) ? bytes + stats.codeSize : bytes;
    }
}
