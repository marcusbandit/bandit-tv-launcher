package me.efesser.flauncher;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/** Opens the home screen again after an update, instead of whichever other launcher stepped in. */
public class UpdatedReceiver extends BroadcastReceiver
{
    @Override
    public void onReceive(Context context, Intent intent)
    {
        context.startActivity(new Intent(context, MainActivity.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
    }
}
