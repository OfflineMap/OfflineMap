import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'nearby_controller.dart';

class NearbyScreen extends ConsumerStatefulWidget {
  const NearbyScreen({super.key});

  @override
  ConsumerState<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends ConsumerState<NearbyScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(ref.read(nearbyControllerProvider).startPassiveAdvertising());
    });
  }

  @override
  Widget build(BuildContext context) {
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
            if (controller.incomingExchangeRequest != null) ...[
              const SizedBox(height: 16),
              _IncomingRequestPanel(controller: controller),
            ],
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
            Chip(
              avatar: const Icon(Icons.sync_alt, size: 18),
              label: Text(controller.exchangeStatus.label),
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
    final discovering = controller.isDiscovering;
    final canRequest = controller.canRequestExchange;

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
                  : discovering
                  ? controller.stopDiscovery
                  : controller.startDeviceSearch,
              icon: Icon(discovering ? Icons.stop : Icons.radar),
              label: Text(
                discovering ? 'Stop discovery' : 'Start device search',
              ),
            ),
            OutlinedButton.icon(
              onPressed: canRequest ? controller.sendExchangeRequest : null,
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Exchange request'),
            ),
          ],
        ),
      ],
    );
  }
}

class _IncomingRequestPanel extends StatelessWidget {
  const _IncomingRequestPanel({required this.controller});

  final NearbyController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final request = controller.incomingExchangeRequest;

    if (request == null) {
      return const SizedBox.shrink();
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.primary),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('정보교환 요청이 왔습니다!', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('요청자: ${request.senderName}'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: controller.isBusy
                      ? null
                      : controller.acceptExchangeRequest,
                  child: const Text('수락'),
                ),
                OutlinedButton(
                  onPressed: controller.isBusy
                      ? null
                      : controller.rejectExchangeRequest,
                  child: const Text('거절'),
                ),
              ],
            ),
          ],
        ),
      ),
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
          ...endpoints.map((endpoint) {
            final selected = endpoint.id == controller.selectedEndpointId;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                selected: selected,
                leading: const Icon(Icons.bluetooth_searching),
                title: Text(endpoint.name),
                subtitle: Text(endpoint.id),
                onTap: () => controller.selectEndpoint(endpoint.id),
                trailing: FilledButton(
                  onPressed: controller.isBusy || controller.isConnecting
                      ? null
                      : () => controller.connectTo(endpoint.id),
                  child: Text(
                    controller.isConnecting && selected
                        ? 'Requesting'
                        : 'Exchange',
                  ),
                ),
              ),
            );
          }),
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
