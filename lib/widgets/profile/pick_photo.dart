import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/photo_shrink.dart';
import '../../data/models/school_bio.dart';
import 'photo_crop_screen.dart';

part 'pick_photo_pick_photo.dart';
part 'pick_photo_read.dart';

enum _Source { gallery, camera, scan, recovered }

