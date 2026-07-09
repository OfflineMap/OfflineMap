import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'nearby_controller.dart';

class NearbyScreen extends ConsumerWidget {
  const NearbyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(nearbyControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('RE:LINK Nearby')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _StatusPanel(controller: controller),
            const SizedBox(height: 16),
            _PermissionPanel(controller: controller),
            const SizedBox(height: 16),
            _ActionPanel(controller: controller),
            const SizedBox(height: 16),
            _EndpointPanel(controller: controller),
            const SizedBox(height: 16),
            _LogPanel(logs: controller.logs),
          ],
        ),
      ),
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.controller});

  final NearbyController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final connected = controller.connectedEndpointId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Device', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(
              avatar: const Icon(Icons.phone_android, size: 18),
              label: Text(controller.deviceName),
            ),
            Chip(
              avatar: const Icon(Icons.campaign, size: 18),
              label: Text(
                controller.isAdvertising ? 'Advertising' : 'Not advertising',
              ),
            ),
            Chip(
              avatar: const Icon(Icons.radar, size: 18),
              label: Text(
                controller.isDiscovering ? 'Discovering' : 'Not discovering',
              ),
            ),
            Chip(
              avatar: const Icon(Icons.link, size: 18),
              label: Text(connected == null ? 'Disconnected' : 'Connected'),
            ),
          ],
        ),
        if (connected != null) ...[
          const SizedBox(height: 8),
          SelectableText(
            'Endpoint: $connected',
            style: theme.textTheme.bodySmall,
          ),
        ],
        if (controller.lastError != null) ...[
          const SizedBox(height: 8),
          Text(
            controller.lastError!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}

class _PermissionPanel extends StatelessWidget {
  const _PermissionPanel({required this.controller});

  final NearbyController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final snapshot = controller.permissionSnapshot;
    final canUseNearby = snapshot?.canUseNearby ?? false;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  canUseNearby ? Icons.verified_user : Icons.warning_amber,
                  color: canUseNearby
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Text('Permissions', style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 8),
            Text(controller.permissionSummary),
            if (snapshot?.androidSdkInt != null) ...[
              const SizedBox(height: 4),
              Text(
                'Android SDK ${snapshot!.androidSdkInt}',
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: controller.isBusy
                      ? null
                      : controller.checkPermissions,
                  icon: const Icon(Icons.fact_check),
                  label: const Text('Check'),
                ),
                FilledButton.icon(
                  onPressed: controller.isBusy
                      ? null
                      : controller.requestPermissions,
                  icon: const Icon(Icons.security),
                  label: const Text('Request'),
                ),
                if (snapshot?.hasPermanentDenial ?? false)
                  TextButton.icon(
                    onPressed: controller.openSettings,
                    icon: const Icon(Icons.settings),
                    label: const Text('Open settings'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionPanel extends StatelessWidget {
  const _ActionPanel({required this.controller});

  final NearbyController controller;

  @override
  Widget build(BuildContext context) {
    final connected = controller.connectedEndpointId != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nearby controls', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: controller.isBusy
                  ? null
                  : controller.isAdvertising
                  ? controller.stopAdvertising
                  : controller.startAdvertising,
              icon: Icon(
                controller.isAdvertising ? Icons.stop : Icons.campaign,
              ),
              label: Text(
                controller.isAdvertising
                    ? 'Stop advertising'
                    : 'Start advertising',
              ),
            ),
            FilledButton.icon(
              onPressed: controller.isBusy
                  ? null
                  : controller.isDiscovering
                  ? controller.stopDiscovery
                  : controller.startDiscovery,
              icon: Icon(controller.isDiscovering ? Icons.stop : Icons.radar),
              label: Text(
                controller.isDiscovering ? 'Stop discovery' : 'Start discovery',
              ),
            ),
            OutlinedButton.icon(
              onPressed: controller.isBusy || !connected
                  ? null
                  : controller.sendHello,
              icon: const Icon(Icons.send),
              label: const Text('Send hello'),
            ),
          ],
        ),
      ],
    );
  }
}

class _EndpointPanel extends StatelessWidget {
  const _EndpointPanel({required this.controller});

  final NearbyController controller;

  @override
  Widget build(BuildContext context) {
    final endpoints = controller.endpoints;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Endpoints', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (endpoints.isEmpty)
          const Text('No endpoints found yet.')
        else
          ...endpoints.map(
            (endpoint) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.bluetooth_searching),
                title: Text(endpoint.name),
                subtitle: Text(endpoint.id),
                trailing: FilledButton(
                  onPressed: controller.isBusy || controller.isConnecting
                      ? null
                      : () => controller.connectTo(endpoint.id),
                  child: Text(
                    controller.isConnecting ? 'Connecting' : 'Connect',
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _LogPanel extends StatelessWidget {
  const _LogPanel({required this.logs});

  final List<String> logs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Event log', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (logs.isEmpty)
          const Text('No events yet.')
        else
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SelectableText(
                logs.join('\n'),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
      ],
    );
  }
}
