import 'package:flutter/foundation.dart';

/// Lets a screen pushed on top of `StudentShell` (like the Virtual
/// Labs subject screen, e.g. Biology Lab) request a bottom-tab switch
/// on the shell underneath it, without needing a direct reference to
/// the shell's own State.
///
/// Usage: the pushed screen calls [requestTab] with the tab index it
/// wants, then pops back to the shell (which is always the bottom of
/// the navigation stack after sign-in). The shell listens to this
/// controller and animates to the requested tab once the request
/// comes in.
class StudentTabController extends ValueNotifier<int?> {
  StudentTabController._() : super(null);

  static final StudentTabController instance =
  StudentTabController._();

  void requestTab(int index) {
    value = index;
  }

  /// Called by the shell once it has acted on a request, so the same
  /// request doesn't fire again the next time this notifier is read.
  void clear() {
    value = null;
  }
}
