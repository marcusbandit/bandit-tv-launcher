package me.efesser.flauncher;

import android.content.Context;
import android.content.Intent;
import android.media.tv.TvContract;
import android.media.tv.TvInputInfo;
import android.media.tv.TvInputManager;

import java.io.Serializable;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * Devices plugged into the TV that name themselves over HDMI-CEC, such as a set-top box, shown
 * as tiles next to the apps. They travel as applications whose package name carries this prefix.
 */
public class TvInputs
{
    public static final String PREFIX = "tvinput:";

    public static List<Map<String, Serializable>> list(Context context)
    {
        List<Map<String, Serializable>> inputs = new ArrayList<>();
        TvInputManager manager = (TvInputManager) context.getSystemService(Context.TV_INPUT_SERVICE);
        if (manager == null) {
            return inputs;
        }

        for (TvInputInfo input : manager.getTvInputList()) {
            // Only a CEC device has a parent: the HDMI port it is plugged into
            if (!input.isPassthroughInput() || input.getParentId() == null) {
                continue;
            }

            CharSequence label = input.loadLabel(context);
            inputs.add(Map.of(
                    "name", label == null ? "HDMI" : label.toString(),
                    "packageName", PREFIX + input.getId(),
                    "version", "",
                    "sideloaded", false));
        }

        return inputs;
    }

    public static Intent intent(String id)
    {
        return new Intent(Intent.ACTION_VIEW,
                TvContract.buildChannelUriForPassthroughInput(id.substring(PREFIX.length())));
    }
}
