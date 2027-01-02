// Every five minutes: notifies the owners of reminders whose time has come.
// `notifyAt` is then cleared, so each is sent once; the reminder itself stays
// until its owner marks it done.

export const REMINDER_CRON = '*/5 * * * *';

// Keeps one run inside the Worker's subrequest limit.
const MAX_PER_RUN = 10;

async function notify(env, tools, reminder) {
  const tokens = await tools.query(env, `/notification_devices/${reminder.uid}`, {
    from: [{ collectionId: 'tokens' }],
    limit: 3,
  });
  for (const device of tokens) {
    const result = await tools.sendPush(env, device.token, {
      id: '',
      title: 'Reminder',
      body: reminder.text,
      data: { reminder: '1' },
    });
    if (result.invalid) {
      await tools.deleteDocument(env, `notification_devices/${reminder.uid}/tokens/${device.id}`);
    }
  }
}

export async function runReminderJob(env, tools, now = new Date()) {
  const due = await tools.query(env, '', {
    from: [{ collectionId: 'reminders' }],
    where: {
      fieldFilter: {
        field: { fieldPath: 'notifyAt' },
        op: 'LESS_THAN_OR_EQUAL',
        value: { timestampValue: now.toISOString() },
      },
    },
    limit: MAX_PER_RUN,
  });
  let sent = 0;
  for (const reminder of due) {
    try {
      await notify(env, tools, reminder);
      await tools.mergeDocument(env, `reminders/${reminder.id}`, { notifyAt: null });
      sent += 1;
    } catch (e) {
      console.error(`Reminder ${reminder.id} not sent; will retry`, e);
    }
  }
  return { sent };
}
