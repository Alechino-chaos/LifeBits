import '../models/extracted_info.dart';

abstract class AiExtractionService {
  Future<ExtractedInfo> extract(String rawText);
}
