import 'dart:io';

import 'package:dojjo/src/jj.dart';
import 'package:dojjo/src/util/extensions.dart';
import 'package:path/path.dart' as p;

/// The shared .jj dir for the repo. In a primary workspace, `.jj/repo` is a
/// directory; in secondary workspaces it's a text file pointing to the
/// primary's `.jj/repo`. We resolve back to the parent `.jj` dir either way.
Future<String> _jjDir() async {
  final jjDir = p.join(await workspaceRoot(), '.jj');
  final repoEntry = File(p.join(jjDir, 'repo'));
  if (repoEntry.existsSync() && FileSystemEntity.typeSync(repoEntry.path) == FileSystemEntityType.file) {
    final repoPath = repoEntry.readAsStringSync().trim();
    return p.dirname(repoPath);
  }
  return jjDir;
}

/// The root of the primary (default) workspace.
Future<String> primaryWorkspaceRoot() async => p.dirname(await _jjDir());

/// jj workspace name for the primary checkout (e.g. `default`), or `default` if none matches.
Future<String> primaryWorkspaceName() async {
  final primaryRoot = p.canonicalize(await primaryWorkspaceRoot());
  final workspaces = await workspaceListRich();
  for (final workspace in workspaces) {
    final root = await workspaceRoot(workspace.name).ignoreErrors<CommandError>();
    if (root != null && p.canonicalize(root) == primaryRoot) {
      return workspace.name;
    }
  }
  return 'default';
}

/// Looks up a workspace name by canonical root path.
String? workspaceNameForRoot(String primaryRoot, Map<String, String> workspaceRootsByName) {
  final canonicalPrimary = p.canonicalize(primaryRoot);
  for (final entry in workspaceRootsByName.entries) {
    if (p.canonicalize(entry.value) == canonicalPrimary) {
      return entry.key;
    }
  }
  return null;
}

Future<File> _jjStateFile() async => File(p.join(await _jjDir(), 'djo-state'));

/// The djo logs directory, shared across all workspaces.
Future<String> logsDir() async => p.join(await _jjDir(), 'djo', 'logs');

/// Load the previous workspace name, or `null` if none is recorded.
Future<String?> loadPreviousWorkspace() async {
  final file = await _jjStateFile();
  if (!file.existsSync()) return null;
  return file.readAsStringSync().trim().nonEmptyOrNull;
}

/// Save the current workspace name as the previous workspace.
Future<void> savePreviousWorkspace(String name) async {
  (await _jjStateFile()).writeAsStringSync('$name\n');
}

/// Clear the previous-workspace pointer (e.g. when the workspace it pointed to
/// has been removed, so it can never reference a deleted or current workspace).
Future<void> clearPreviousWorkspace() async {
  final file = await _jjStateFile();
  if (file.existsSync()) file.deleteSync();
}

/// Clear the previous-workspace pointer if it references any of [removedNames],
/// so `switch -` never points at a workspace that no longer exists.
///
/// Call this *before* deleting the workspace directory: the state file is
/// resolved relative to the current workspace, which must still exist.
Future<void> clearPreviousWorkspaceIfRemoved(Iterable<String> removedNames) async {
  final previous = await loadPreviousWorkspace();
  if (previous != null && removedNames.contains(previous)) {
    await clearPreviousWorkspace();
  }
}
