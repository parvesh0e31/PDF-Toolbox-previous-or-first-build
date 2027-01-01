import 'dart:io';

class OutputFileCopyService {
  Future<File> saveCopy({
    required File source,
    required String destinationPath,
  }) async {
    final extension = source.uri.pathSegments.last.split('.').last;
    final path = destinationPath.toLowerCase().endsWith('.$extension')
        ? destinationPath
        : '$destinationPath.$extension';
    final destination = File(path);
    if (source.absolute.path == destination.absolute.path) {
      return source;
    }
    return source.copy(destination.path);
  }
}
