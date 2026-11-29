import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { SignJWT, importPKCS8 } from 'https://esm.sh/jose@5';

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

async function getFirebaseAccessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const privateKey = await importPKCS8(sa.private_key, 'RS256');
  const jwt = await new SignJWT({
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
  })
    .setProtectedHeader({ alg: 'RS256', typ: 'JWT' })
    .setIssuer(sa.client_email)
    .setSubject(sa.client_email)
    .setAudience('https://oauth2.googleapis.com/token')
    .setIssuedAt(now)
    .setExpirationTime(now + 3600)
    .sign(privateKey);

  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }),
  });

  if (!res.ok) {
    throw new Error(`Google OAuth error: ${await res.text()}`);
  }
  const data = await res.json();
  return data.access_token;
}

function getPktTodayDateString(): string {
  // Pakistan Standard Time (UTC+5)
  const pktNow = new Date(Date.now() + 5 * 60 * 60 * 1000);
  return pktNow.toISOString().slice(0, 10);
}

function diffDays(dueDateStr: string, todayStr: string): number {
  const dueMs = Date.parse(`${dueDateStr}T00:00:00Z`);
  const todayMs = Date.parse(`${todayStr}T00:00:00Z`);
  return Math.round((dueMs - todayMs) / (1000 * 60 * 60 * 24));
}

Deno.serve(async (req) => {
  try {
    const authHeader = req.headers.get('Authorization') ?? '';
    const cronSecret = Deno.env.get('CRON_SECRET') ?? '';
    if (!cronSecret || authHeader !== `Bearer ${cronSecret}`) {
      return new Response(JSON.stringify({ error: 'Unauthorized' }), {
        status: 401,
        headers: { 'Content-Type': 'application/json' },
      });
    }

    const saRaw = Deno.env.get('FIREBASE_SERVICE_ACCOUNT');
    if (!saRaw) {
      throw new Error('FIREBASE_SERVICE_ACCOUNT secret is not configured');
    }
    const sa: ServiceAccount = JSON.parse(saRaw);

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const supabase = createClient(supabaseUrl, serviceRoleKey);

    const todayStr = getPktTodayDateString();

    const { data: bills, error: billsErr } = await supabase
      .from('bills')
      .select(`
        id,
        due_date,
        package_name_snapshot,
        amount_pkr,
        status,
        last_reminded_at,
        customers!inner (
          deleted_at,
          profiles (
            full_name,
            fcm_token
          )
        )
      `)
      .in('status', ['unpaid', 'overdue'])
      .is('customers.deleted_at', null);

    if (billsErr) throw billsErr;

    const accessToken = await getFirebaseAccessToken(sa);
    const fcmEndpoint = `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`;

    let sentCount = 0;
    let skippedCount = 0;

    for (const bill of bills ?? []) {
      const customer = Array.isArray(bill.customers) ? bill.customers[0] : bill.customers;
      const profile = Array.isArray(customer?.profiles) ? customer.profiles[0] : customer?.profiles;
      const fcmToken: string | null = profile?.fcm_token ?? null;
      const customerName: string = profile?.full_name?.trim() || 'Valued Customer';

      // Avoid duplicate reminders on the same PKT calendar day
      if (bill.last_reminded_at) {
        const lastPktDay = new Date(Date.parse(bill.last_reminded_at) + 5 * 60 * 60 * 1000)
          .toISOString()
          .slice(0, 10);
        if (lastPktDay === todayStr) {
          skippedCount++;
          continue;
        }
      }

      const daysUntilDue = diffDays(bill.due_date, todayStr);
      let title = 'NexGen Telecommunication';
      let body: string | null = null;

      if (daysUntilDue === 2) {
        title = 'Upcoming Bill Reminder';
        body = `Salam ${customerName}, your NexGen internet bill of PKR ${bill.amount_pkr} (${bill.package_name_snapshot}) is due in 2 days on ${bill.due_date}. Pay on time to enjoy uninterrupted service.`;
      } else if (daysUntilDue === 1) {
        title = 'Bill Due Tomorrow';
        body = `Salam ${customerName}, friendly reminder: your NexGen bill of PKR ${bill.amount_pkr} (${bill.package_name_snapshot}) is due tomorrow (${bill.due_date}). Please clear your dues on time.`;
      } else if (daysUntilDue === 0) {
        title = 'Bill Due Today';
        body = `Salam ${customerName}, your NexGen internet bill of PKR ${bill.amount_pkr} (${bill.package_name_snapshot}) is due today. Please submit your payment to avoid interruption.`;
      } else if (daysUntilDue < 0) {
        title = 'Overdue Bill Alert';
        body = `Salam ${customerName}, your NexGen bill of PKR ${bill.amount_pkr} is now overdue. Please pay immediately to avoid suspension of your internet connection.`;
      }

      if (!body || !fcmToken) {
        skippedCount++;
        continue;
      }

      const fcmRes = await fetch(fcmEndpoint, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${accessToken}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          message: {
            token: fcmToken,
            notification: { title, body },
            android: {
              priority: 'HIGH',
              notification: { sound: 'default' },
            },
          },
        }),
      });

      if (fcmRes.ok) {
        sentCount++;
        await supabase
          .from('bills')
          .update({
            last_reminded_at: new Date().toISOString(),
            ...(daysUntilDue < 0 && bill.status === 'unpaid' ? { status: 'overdue' } : {}),
          })
          .eq('id', bill.id);
      } else {
        console.error(`FCM failed for bill ${bill.id}:`, await fcmRes.text());
        skippedCount++;
      }
    }

    return new Response(
      JSON.stringify({ ok: true, date_pkt: todayStr, sent: sentCount, skipped: skippedCount }),
      { headers: { 'Content-Type': 'application/json' } }
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ ok: false, error: (err as Error).message }),
      { status: 500, headers: { 'Content-Type': 'application/json' } }
    );
  }
});