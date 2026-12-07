import 'package:flutter/material.dart';

import '../../domain/entities/file_system_node.dart';

const imageExtensions = {'png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp'};
const textExtensions = {
  'txt', 'md', 'json', 'xml', 'html', 'htm', 'css', 'js', 'ts', 'dart',
  'yaml', 'yml', 'csv', 'log', 'ini', 'conf', 'sh', 'bat', 'properties',
};
const audioExtensions = {'mp3', 'wav', 'ogg', 'flac', 'm4a', 'aac'};
const videoExtensions = {'mp4', 'mkv', 'avi', 'webm', 'mov', '3gp'};
const archiveExtensions = {'zip'};

IconData iconForNode(FileSystemNode node) {
  if (node.isDirectory) return Icons.folder_outlined;
  final ext = node.extension;
  if (imageExtensions.contains(ext)) return Icons.image_outlined;
  if (audioExtensions.contains(ext)) return Icons.music_note_outlined;
  if (videoExtensions.contains(ext)) return Icons.movie_outlined;
  if (archiveExtensions.contains(ext)) return Icons.folder_zip_outlined;
  if (textExtensions.contains(ext)) return Icons.description_outlined;
  if (ext == 'pdf') return Icons.picture_as_pdf_outlined;
  if (const {'apk', 'exe', 'msi', 'deb'}.contains(ext)) return Icons.apps;
  return Icons.insert_drive_file_outlined;
}
