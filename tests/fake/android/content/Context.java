package android.content;

import java.io.File;

/** Stands in for Android's Context when the tests run on a computer: two folders, nothing else. */
public class Context {
    private final File folder;

    public Context(File folder) {
        this.folder = folder;
    }

    public File getFilesDir() {
        return new File(folder, "files");
    }

    public File getCacheDir() {
        return new File(folder, "cache");
    }
}
