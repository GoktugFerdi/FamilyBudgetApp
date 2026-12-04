import 'package:family_budget_app/presentation/providers/draft_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// KVKK uyumlu bildirim okuma onay ekranı.
/// Kullanıcı checkbox'ı işaretlemeden "Etkinleştir" butonu aktif olmaz.
class NotificationConsentScreen extends ConsumerStatefulWidget {
  const NotificationConsentScreen({super.key});

  @override
  ConsumerState<NotificationConsentScreen> createState() =>
      _NotificationConsentScreenState();
}

class _NotificationConsentScreenState
    extends ConsumerState<NotificationConsentScreen> {
  bool _agreed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('enable_auto_capture'.tr(ref)),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // İkon + Başlık
            Center(
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.notifications_active_outlined,
                      size: 40,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'notification_consent_title'.tr(ref),
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Nasıl Çalışır
            _InfoCard(
              icon: Icons.check_circle_outline,
              color: Colors.green,
              title: 'Neler Yapılır',
              items: const [
                'Banka uygulamalarından gelen harcama bildirimlerini okur',
                'Tutar, mağaza ve tarih bilgisini otomatik algılar',
                'Taslak olarak "Otomatik Eklenenler" listesine düşürür',
                'Siz onaylayana kadar kayıt oluşturmaz',
              ],
            ),
            const SizedBox(height: 16),
            _InfoCard(
              icon: Icons.block,
              color: Colors.red,
              title: 'Neler Yapılmaz',
              items: const [
                'WhatsApp, sosyal medya gibi bildirimler okunmaz',
                'Ham bildirim metni hiçbir sunucuya gönderilmez',
                'Başka uygulamaların bildirimleri işlenmez',
                'Siz devre dışı bırakana kadar çalışmaz',
              ],
            ),
            const SizedBox(height: 24),

            // KVKK Uyarısı
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant,
                ),
              ),
              child: Text(
                'notification_consent_desc'.tr(ref),
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 24),

            // Onay Checkbox
            Card(
              child: CheckboxListTile(
                value: _agreed,
                onChanged: (v) => setState(() => _agreed = v ?? false),
                title: Text(
                  'notification_consent_agree'.tr(ref),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 24),

            // Etkinleştir Butonu
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.notifications_active),
                label: Text('enable_auto_capture'.tr(ref)),
                onPressed: _agreed
                    ? () async {
                        await ref
                            .read(notificationConsentProvider.notifier)
                            .setConsent(true);
                        if (mounted) Navigator.pop(context);
                      }
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: Text('cancel'.tr(ref)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final List<String> items;

  const _InfoCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.arrow_right, size: 18, color: color),
                    const SizedBox(width: 4),
                    Expanded(child: Text(item)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
