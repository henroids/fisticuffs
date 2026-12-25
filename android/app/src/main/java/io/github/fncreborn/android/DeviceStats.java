package io.github.fncreborn.android;

import android.app.ActivityManager;
import android.content.Context;
import android.os.SystemClock;
import android.util.Log;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * CPU and GPU load, the hottest temperature in the chip, fan and memory for the frame rate counter, from what the
 * system lets an app read. Anything unreadable on a device (many sysfs files
 * are blocked for apps) is left out rather than shown as zero.
 */
final class DeviceStats {
    private static final String[] GPU_BUSY_PERCENT = {
        "/sys/class/kgsl/kgsl-3d0/gpu_busy_percentage",  // Adreno: "45 %"
        "/sys/class/misc/mali0/device/utilization",       // some Mali kernels
    };
    private static final String GPU_BUSY_COUNTERS = "/sys/class/kgsl/kgsl-3d0/gpubusy";

    private final Context context;
    private final int cores = Runtime.getRuntime().availableProcessors();
    private final List<File> chipZones = new ArrayList<>();
    // The first of the files above that this device lets an app read, or null. Found once:
    // Android writes a line to its log for each refusal.
    private final File gpuBusy;
    private final boolean gpuCounters = read(new File(GPU_BUSY_COUNTERS)) != null;
    private File fan;
    private float fanMost;
    private long lastCpuTicks = -1;
    private long lastCpuTime;

    DeviceStats(Context context) {
        this.context = context.getApplicationContext();
        gpuBusy = firstReadable(GPU_BUSY_PERCENT);
        findFan();
        for (File zone : list("/sys/class/thermal")) {
            String type = read(new File(zone, "type"));
            File temp = new File(zone, "temp");
            if (type == null || readTemperature(temp) == null) {
                continue;
            }
            type = type.toLowerCase(Locale.US);
            if (type.startsWith("cpu") || type.contains("cpuss") || type.startsWith("gpu")
                    || type.contains("gpuss")) {
                chipZones.add(temp);
            }
        }
    }

    /** The numbers by their label, in the order to show them. */
    Map<String, String> values() {
        Map<String, String> values = new LinkedHashMap<>();
        add(values, "CPU", cpuPercent(), "%");
        add(values, "GPU", gpuPercent(), "%");
        add(values, "Temp", hottest(chipZones), "°");
        add(values, "Fan", fanPercent(), "%");
        add(values, "RAM", ramPercent(), "%");
        return values;
    }

    private static void add(Map<String, String> values, String label, Number value, String unit) {
        if (value != null) {
            values.put(label, Math.round(value.floatValue()) + unit);
        }
    }

    /**
     * Where devices with a fan tell how hard it runs: a file with the value and either a file
     * with its highest value or that value itself. Which of them exist is written to the log.
     */
    private void findFan() {
        List<File[]> found = new ArrayList<>();
        for (File device : list("/sys/class/thermal")) {
            String type = read(new File(device, "type"));
            if (type != null && type.toLowerCase(Locale.US).contains("fan")) {
                found.add(new File[] {new File(device, "cur_state"), new File(device, "max_state")});
            }
        }
        for (File device : list("/sys/class/hwmon")) {
            found.add(new File[] {new File(device, "pwm1"), null});
        }
        for (File device : list("/sys/class")) {
            // AYN's handhelds.
            if (device.getName().startsWith("gpio5_pwm")) {
                found.add(new File[] {new File(device, "duty"), new File(device, "period")});
            }
        }
        for (File[] files : found) {
            String value = read(files[0]);
            String most = files[1] != null ? read(files[1]) : "255";
            if (files[0].exists()) {
                Log.i("FNCReborn", "Fan: " + files[0] + " = " + value + " of " + most);
            }
            if (fan == null && number(value) != null && number(most) != null && number(most) > 0) {
                fan = files[0];
                fanMost = number(most);
            }
        }
    }

    private static File[] list(String folder) {
        File[] files = new File(folder).listFiles();
        return files != null ? files : new File[0];
    }

    private static Float number(String text) {
        try {
            return text != null ? Float.valueOf(text) : null;
        } catch (NumberFormatException e) {
            return null;
        }
    }

    private Float fanPercent() {
        Float value = fan != null ? number(read(fan)) : null;
        return value != null ? Math.min(100, value * 100 / fanMost) : null;
    }

    /** Memory in use on the whole device. */
    private Float ramPercent() {
        ActivityManager.MemoryInfo memory = new ActivityManager.MemoryInfo();
        context.getSystemService(ActivityManager.class).getMemoryInfo(memory);
        return memory.totalMem > 0
                ? (memory.totalMem - memory.availMem) * 100f / memory.totalMem : null;
    }

    /** This app's CPU time since the last call, as a share of all cores. */
    private Integer cpuPercent() {
        String stat = read(new File("/proc/self/stat"));
        if (stat == null) {
            return null;
        }
        // Fields after the command name, which is in parentheses and may contain spaces;
        // utime and stime are fields 14 and 15, in clock ticks of 1/100 s.
        String[] fields = stat.substring(stat.lastIndexOf(')') + 2).split(" ");
        long ticks;
        try {
            ticks = Long.parseLong(fields[11]) + Long.parseLong(fields[12]);
        } catch (RuntimeException e) {
            return null;
        }
        long now = SystemClock.elapsedRealtime();
        Integer percent = null;
        if (lastCpuTicks >= 0 && now > lastCpuTime) {
            double seconds = (now - lastCpuTime) / 1000.0;
            percent = (int) Math.round((ticks - lastCpuTicks) / (seconds * 100.0 * cores) * 100.0);
        }
        lastCpuTicks = ticks;
        lastCpuTime = now;
        return percent;
    }

    private static File firstReadable(String[] paths) {
        for (String path : paths) {
            File file = new File(path);
            if (read(file) != null) {
                return file;
            }
        }
        return null;
    }

    private Integer gpuPercent() {
        Float percent = gpuBusy != null ? number(read(gpuBusy).replace("%", "").trim()) : null;
        if (percent != null) {
            return Math.round(percent);
        }
        // Adreno: "busy total" since the last read.
        String counters = gpuCounters ? read(new File(GPU_BUSY_COUNTERS)) : null;
        if (counters != null) {
            String[] parts = counters.trim().split("\\s+");
            try {
                long busy = Long.parseLong(parts[0]);
                long total = Long.parseLong(parts[1]);
                if (total > 0) {
                    return (int) Math.round(busy * 100.0 / total);
                }
            } catch (RuntimeException ignored) {
                // Unreadable format.
            }
        }
        return null;
    }

    private static Float hottest(List<File> zones) {
        Float hottest = null;
        for (File zone : zones) {
            Float temp = readTemperature(zone);
            if (temp != null && (hottest == null || temp > hottest)) {
                hottest = temp;
            }
        }
        return hottest;
    }

    /** Degrees Celsius; thermal zones report millidegrees, a few report degrees. */
    private static Float readTemperature(File file) {
        String value = read(file);
        if (value == null) {
            return null;
        }
        try {
            float raw = Float.parseFloat(value.trim());
            float celsius = raw > 1000 ? raw / 1000f : raw;
            // Unused zones report nonsense such as 0 or negative values.
            return celsius > 0 && celsius < 150 ? celsius : null;
        } catch (NumberFormatException e) {
            return null;
        }
    }

    private static String read(File file) {
        try {
            return new String(Files.readAllBytes(file.toPath()), StandardCharsets.UTF_8).trim();
        } catch (Exception e) {
            return null;
        }
    }
}
