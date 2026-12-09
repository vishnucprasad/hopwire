import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/domain/endpoint_list_logic.dart';
import 'package:hopwire/features/endpoints/presentation/dirty_endpoints_provider.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_actions.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_list_item.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_list_providers.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_providers.dart';

/// Left pane of the Endpoints screen: count, Create Endpoint, search and
/// the list of endpoints in the current workspace.
class EndpointListPane extends ConsumerStatefulWidget {
  const EndpointListPane({super.key});

  @override
  ConsumerState<EndpointListPane> createState() => _EndpointListPaneState();
}

class _EndpointListPaneState extends ConsumerState<EndpointListPane> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    // Restore the text if the user left this screen and came back.
    _search = TextEditingController(text: ref.read(endpointSearchProvider));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    ref.read(endpointSearchProvider.notifier).set('');
  }

  Future<void> _create() async {
    final created = await EndpointActions.create(context, ref);
    // Make sure the new endpoint isn't hidden by an active filter.
    if (created) _clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    final query = ref.watch(endpointSearchProvider);
    final selectedId = ref.watch(effectiveSelectedEndpointIdProvider);

    final Widget body = switch (ref.watch(endpointSummariesProvider)) {
      AsyncData(:final value) => _list(
          all: value,
          visible: filterEndpoints(value, query),
          query: query,
          selectedId: selectedId,
        ),
      AsyncError(:final error) => _message(context, 'Could not load endpoints.\n$error'),
      _ => const Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
    };

    final total = switch (ref.watch(endpointSummariesProvider)) {
      AsyncData(:final value) => value.length,
      _ => 0,
    };
    final shown = switch (ref.watch(endpointSummariesProvider)) {
      AsyncData(:final value) => filterEndpoints(value, query).length,
      _ => 0,
    };

    return Container(
      decoration: BoxDecoration(
        color: h.sidebar,
        border: Border(right: BorderSide(color: h.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(context, total: total, shown: shown, filtering: query.trim().isNotEmpty),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _header(
    BuildContext context, {
    required int total,
    required int shown,
    required bool filtering,
  }) {
    final h = context.hopwire;
    final label = Theme.of(context).textTheme.labelSmall;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: h.border)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                filtering ? '$shown OF $total ENDPOINTS' : '$total ENDPOINTS',
                style: label?.copyWith(color: h.onSurfaceMuted),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _create,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 28),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s8,
                  ),
                  textStyle: label,
                ),
                icon: const Icon(Icons.add, size: 14),
                label: const Text('Create Endpoint'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          TextField(
            controller: _search,
            style: Theme.of(context).textTheme.bodySmall,
            decoration: const InputDecoration(
              hintText: 'Filter routes...',
              prefixIcon: Icon(Icons.search, size: 14),
            ),
            onChanged: (v) => ref.read(endpointSearchProvider.notifier).set(v),
          ),
        ],
      ),
    );
  }

  Widget _list({
    required List<EndpointSummary> all,
    required List<EndpointSummary> visible,
    required String query,
    required int? selectedId,
  }) {
    if (all.isEmpty) {
      return _message(
        context,
        'No endpoints in this workspace yet.',
        action: FilledButton(
          onPressed: _create,
          child: const Text('Create Endpoint'),
        ),
      );
    }
    if (visible.isEmpty) {
      return _message(context, 'No endpoints match “${query.trim()}”.');
    }

    final dirtyIds = ref.watch(dirtyEndpointsProvider);

    return ListView.builder(
      itemCount: visible.length,
      itemBuilder: (context, i) {
        final ep = visible[i];
        return EndpointListItem(
          key: ValueKey(ep.id),
          endpoint: ep,
          selected: ep.id == selectedId,
          dirty: dirtyIds.contains(ep.id),
          onTap: () => ref.read(selectedEndpointProvider.notifier).select(ep.id),
          onDuplicate: () => EndpointActions.duplicate(context, ref, ep),
          onToggleEnabled: () => EndpointActions.toggleEnabled(ref, ep),
          onDelete: () => EndpointActions.delete(context, ref, ep),
        );
      },
    );
  }

  Widget _message(BuildContext context, String text, {Widget? action}) {
    final h = context.hopwire;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: h.onSurfaceMuted),
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.s12),
              action,
            ],
          ],
        ),
      ),
    );
  }
}
