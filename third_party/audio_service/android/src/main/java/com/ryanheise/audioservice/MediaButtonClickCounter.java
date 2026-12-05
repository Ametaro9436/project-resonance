package com.ryanheise.audioservice;

/** Collects distinct presses of the generic media button on the session callback thread. */
final class MediaButtonClickCounter {
    static final long WINDOW_MS = 300;

    interface Scheduler {
        void postDelayed(Runnable callback, long delayMs);
        void removeCallbacks(Runnable callback);
    }

    interface Listener {
        void onClick(MediaButton button);
    }

    private final Scheduler scheduler;
    private final Listener listener;
    private final Runnable finish = this::dispatch;
    private int count;

    MediaButtonClickCounter(Scheduler scheduler, Listener listener) {
        this.scheduler = scheduler;
        this.listener = listener;
    }

    void press(int repeatCount) {
        if (repeatCount != 0) return;
        scheduler.removeCallbacks(finish);
        if (++count == 3) {
            dispatch();
        } else {
            scheduler.postDelayed(finish, WINDOW_MS);
        }
    }

    void cancel() {
        scheduler.removeCallbacks(finish);
        count = 0;
    }

    private void dispatch() {
        if (count == 0) return;
        MediaButton button = count == 1 ? MediaButton.media
                : count == 2 ? MediaButton.next : MediaButton.previous;
        count = 0;
        listener.onClick(button);
    }
}
