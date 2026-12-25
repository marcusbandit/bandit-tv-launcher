package android.content.pm;

import android.content.pm.PackageStats;

// The system's own interface, missing from the SDK. The class in the system is the one used at runtime.
oneway interface IPackageStatsObserver {
    void onGetStatsCompleted(in PackageStats pStats, boolean succeeded);
}
