import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'endpoint_tab_provider.g.dart';

const kResponseTabIndex = 0;
const kRequestTabIndex = 1;
const kScenariosTabIndex = 2;

/// Which tab of the endpoint editor is open. Shared across endpoints (it
/// stays on Scenarios while you click through endpoints), and settable from
/// elsewhere, e.g. the quit prompt jumping to a scenario that failed to save.
@Riverpod(keepAlive: true)
class EndpointEditorTab extends _$EndpointEditorTab {
  @override
  int build() => kResponseTabIndex;

  void select(int index) => state = index;
}
