package com.ryanheise.audioservice;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/** Invoked by the notification's explicit, immutable delete PendingIntent. */
public final class NotificationDeleteReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        AudioService service = AudioService.instance;
        if (service != null) {
            service.handleDeleteNotification();
        }
    }
}
