class SlmConfig {
  final String name;
  final String parameters;
  final String size;
  final String filename;
  final String defaultLocalPath;

  const SlmConfig({
    required this.name,
    required this.parameters,
    required this.size,
    required this.filename,
    required this.defaultLocalPath,
  });

  static const List<SlmConfig> models = [
    SlmConfig(
      name: 'Qwen2.5-1.5B',
      parameters: '1.5B',
      size: '1.6 GB',
      filename: 'qwen2.5-1.5b-instruct-q4_k_m.tflite',
      defaultLocalPath: 'models/qwen2.5-1.5b-instruct-q4_k_m.tflite',
    ),
    SlmConfig(
      name: 'Gemma2-2B',
      parameters: '2.6B',
      size: '1.8 GB',
      filename: 'gemma2-2b-it-q4_k_m.tflite',
      defaultLocalPath: 'models/gemma2-2b-it-q4_k_m.tflite',
    ),
    SlmConfig(
      name: 'RedPajama-3B',
      parameters: '2.8B',
      size: '2.2 GB',
      filename: 'redpajama-3b-q4_k_m.tflite',
      defaultLocalPath: 'models/redpajama-3b-q4_k_m.tflite',
    ),
  ];
}
