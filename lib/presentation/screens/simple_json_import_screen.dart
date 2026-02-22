import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../../data/services/direct_json_import_service.dart';
import '../../data/repositories/question_repository.dart';
import '../../core/constants/app_constants.dart';
import '../providers/exam_providers.dart';

/// Simple import screen for combined JSON files
/// Format: [{id, question, choices: {A, B, C, D}, correct_answer, explanation}]
class SimpleJsonImportScreen extends ConsumerStatefulWidget {
  const SimpleJsonImportScreen({super.key});

  @override
  ConsumerState<SimpleJsonImportScreen> createState() => _SimpleJsonImportScreenState();
}

class _SimpleJsonImportScreenState extends ConsumerState<SimpleJsonImportScreen> {
  File? _jsonFile;
  String _selectedCertType = AppConstants.certificationTypes.first;
  bool _isImporting = false;
  String? _importStatus;
  int? _questionCount;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Import JSON Questions'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Instructions card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Import Instructions',
                            style: Theme.of(context).textTheme.displaySmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '1. Select a JSON file with combined questions\n'
                        '2. Choose the certification type\n'
                        '3. Click Import to process\n\n'
                        'Expected JSON format:\n'
                        '[{\n'
                        '  "id": 1,\n'
                        '  "question": "Question text?",\n'
                        '  "choices": {"A": "...", "B": "..."},\n'
                        '  "correct_answer": "A",\n'
                        '  "explanation": "..."\n'
                        '}]',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Certification type selection
              Text(
                'Certification Type',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 12),
              
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedCertType,
                      isExpanded: true,
                      items: AppConstants.certificationTypes.map((type) {
                        return DropdownMenuItem(
                          value: type,
                          child: Text(type),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedCertType = value;
                          });
                        }
                      },
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // JSON file selection
              Text(
                'Combined JSON File',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 12),
              
              _buildFileCard(
                title: _jsonFile?.path.split(Platform.pathSeparator).last ?? 'No file selected',
                subtitle: 'Select JSON file with questions',
                icon: Icons.code,
                onTap: _pickJsonFile,
                isSelected: _jsonFile != null,
              ),

              const SizedBox(height: 24),

              // Status message
              if (_importStatus != null) ...[
                Card(
                  color: _importStatus!.contains('Error')
                      ? Theme.of(context).colorScheme.error.withOpacity(0.1)
                      : Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      _importStatus!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Question count display
              if (_questionCount != null && _questionCount! > 0) ...[
                Card(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Ready to import $_questionCount questions',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Import button
              ElevatedButton(
                onPressed: (_jsonFile != null && !_isImporting)
                    ? _importQuestions
                    : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(20),
                ),
                child: _isImporting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Import Questions'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFileCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
    required bool isSelected,
  }) {
    return Card(
      color: isSelected
          ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
          : null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: isSelected
                      ? Colors.white
                      : Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Icon(
                isSelected ? Icons.check_circle : Icons.upload_file,
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickJsonFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    if (result != null && result.files.single.path != null) {
      setState(() {
        _jsonFile = File(result.files.single.path!);
        _importStatus = 'Validating JSON structure...';
        _questionCount = null;
      });

      // Validate the JSON file
      final importService = DirectJsonImportService();
      final validation = await importService.validateJsonStructure(_jsonFile!);

      setState(() {
        if (validation['isValid']) {
          _importStatus = 'Valid JSON file detected';
          _questionCount = validation['valid'];
        } else {
          _importStatus = 'Error: ${validation['errors'].join(', ')}';
          _questionCount = null;
        }
      });
    }
  }

  Future<void> _importQuestions() async {
    if (_jsonFile == null) return;

    setState(() {
      _isImporting = true;
      _importStatus = 'Importing questions from JSON...';
    });

    try {
      // Import questions using the direct JSON import service
      final importService = DirectJsonImportService();
      final questions = await importService.importFromCombinedJson(
        jsonFile: _jsonFile!,
        certificationType: _selectedCertType,
      );

      setState(() {
        _importStatus = 'Saving to database...';
      });

      // Save to database
      final questionRepo = ref.read(questionRepositoryProvider);
      await questionRepo.saveQuestions(questions);

      setState(() {
        _importStatus = 'Success! Imported ${questions.length} questions.';
      });

      // Show success dialog
      if (!mounted) return;
      
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Import Successful'),
          content: Text(
            'Successfully imported ${questions.length} questions for $_selectedCertType',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context); // Go back to home
              },
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (e) {
      setState(() {
        _importStatus = 'Error: $e';
      });
    } finally {
      setState(() {
        _isImporting = false;
      });
    }
  }
}
