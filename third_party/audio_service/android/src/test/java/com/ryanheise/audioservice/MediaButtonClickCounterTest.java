package com.ryanheise.audioservice;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/** Standalone JVM regression test. Run its main method with assertions enabled. */
public final class MediaButtonClickCounterTest {
    public static void main(String[] args) {
        FakeScheduler timer = new FakeScheduler();
        List<MediaButton> events = new ArrayList<>();
        MediaButtonClickCounter counter = new MediaButtonClickCounter(timer, events::add);

        counter.press(0);
        timer.advance(299);
        counter.press(1);
        assert events.isEmpty();
        timer.advance(1);
        assert events.equals(Arrays.asList(MediaButton.media));

        counter.press(0);
        timer.advance(200);
        counter.press(0);
        timer.advance(299);
        assert events.size() == 1;
        timer.advance(1);
        assert events.equals(Arrays.asList(MediaButton.media, MediaButton.next));

        counter.press(0);
        timer.advance(200);
        counter.press(0);
        timer.advance(200);
        counter.press(0);
        assert events.equals(Arrays.asList(
                MediaButton.media, MediaButton.next, MediaButton.previous));
        timer.advance(300);
        assert events.size() == 3;

        counter.press(0);
        counter.cancel();
        timer.advance(300);
        assert events.size() == 3;

        counter.press(0);
        timer.advance(300);
        assert events.get(3) == MediaButton.media;
    }

    private static final class FakeScheduler implements MediaButtonClickCounter.Scheduler {
        private Runnable pending;
        private long remaining;

        @Override
        public void postDelayed(Runnable callback, long delayMs) {
            pending = callback;
            remaining = delayMs;
        }

        @Override
        public void removeCallbacks(Runnable callback) {
            if (pending == callback) pending = null;
        }

        void advance(long elapsedMs) {
            if (pending == null) return;
            remaining -= elapsedMs;
            if (remaining <= 0) {
                Runnable callback = pending;
                pending = null;
                callback.run();
            }
        }
    }
}
