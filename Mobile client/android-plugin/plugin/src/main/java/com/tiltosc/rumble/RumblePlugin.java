package com.tiltosc.rumble;

import android.app.Activity;
import android.content.Context;
import android.os.Build;
import android.os.VibrationEffect;
import android.os.Vibrator;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

public final class RumblePlugin extends GodotPlugin {
    private static final long CONTINUOUS_DURATION_MS = 100;
    private static final long DUTY_CYCLE_PERIOD_MS = 100;
    private static final int DEFAULT_AMPLITUDE = 255;

    private int currentAmplitude = -1;

    public RumblePlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "TiltOSCRumble";
    }

    @UsedByGodot
    public void start_rumble(float amplitude) {
        Vibrator vibrator = getVibrator();
        if (vibrator == null) {
            return;
        }

        int androidAmplitude = Math.round(Math.max(0.0f, Math.min(1.0f, amplitude)) * 255.0f);
        if (androidAmplitude == 0) {
            stop_rumble();
            return;
        }

        if (androidAmplitude == currentAmplitude) {
            return;
        }

        vibrator.cancel();

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (vibrator.hasAmplitudeControl()) {
                long[] timings = { 0, CONTINUOUS_DURATION_MS };
                int[] amplitudes = { 0, androidAmplitude };
                vibrator.vibrate(VibrationEffect.createWaveform(timings, amplitudes, 1));
            } else {
                vibrator.vibrate(createDutyCycleEffect(androidAmplitude));
            }
        } else {
            vibrator.vibrate(createDutyCycleTimings(androidAmplitude), 0);
        }

        currentAmplitude = androidAmplitude;
    }

    @UsedByGodot
    public void stop_rumble() {
        Vibrator vibrator = getVibrator();
        if (vibrator != null) {
            vibrator.cancel();
        }
        currentAmplitude = -1;
    }

    @UsedByGodot
    public boolean has_amplitude_control() {
        Vibrator vibrator = getVibrator();
        return Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
            && vibrator != null
            && vibrator.hasAmplitudeControl();
    }

    private Vibrator getVibrator() {
        Activity activity = getActivity();
        if (activity == null) {
            return null;
        }
        return (Vibrator) activity.getSystemService(Context.VIBRATOR_SERVICE);
    }

    private VibrationEffect createDutyCycleEffect(int amplitude) {
        long[] timings = createDutyCycleTimings(amplitude);
        int[] amplitudes = timings.length == 2
            ? new int[] { 0, DEFAULT_AMPLITUDE }
            : new int[] { 0, DEFAULT_AMPLITUDE, 0 };
        return VibrationEffect.createWaveform(timings, amplitudes, 1);
    }

    private long[] createDutyCycleTimings(int amplitude) {
        long onMs = Math.max(
            1,
            Math.round(amplitude / 255.0 * DUTY_CYCLE_PERIOD_MS)
        );
        long offMs = DUTY_CYCLE_PERIOD_MS - onMs;
        if (onMs == DUTY_CYCLE_PERIOD_MS) {
            return new long[] { 0, onMs };
        }
        return new long[] { 0, onMs, offMs };
    }
}
