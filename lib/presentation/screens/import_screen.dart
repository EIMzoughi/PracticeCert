import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../../data/services/pdf_parser_service.dart';
import '../../data/services/answer_mapper_service.dart';
import '../../data/models/question_model.dart';
import '../../data/repositories/question_repository.dart';
import '../../core/constants/app_constants.dart';
import '../providers/exam_providers.dart';

/// Import screen - Import questions from PDF and answers from CSV/JSON/TXT
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  File? _pdfFile;
  File? _answerFile;
  String _selectedCertType = AppConstants.certificationTypes.first;
  bool _isImporting = false;
  List<Map<String, dynamic>>? _parsedQuestions;
  String? _importStatus;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Import Questions'),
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
                        '1. Select a PDF file containing your questions\n'
                        '2. Select an answer file (CSV, JSON, or TXT)\n'
                        '3. Choose the certification type\n'
                        '4. Click Import to process',
                        style: Theme.of(context).textTheme.bodyMedium,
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

              // PDF file selection
              Text(
                'Question PDF',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 12),
              
              _buildFileCard(
                title: _pdfFile?.path.split(Platform.pathSeparator).last ?? 'No file selected',
                subtitle: 'Select PDF with questions',
                icon: Icons.picture_as_pdf,
                onTap: _pickPdfFile,
                isSelected: _pdfFile != null,
              ),

              const SizedBox(height: 24),

              // Answer file selection
              Text(
                'Answer File',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 12),
              
              _buildFileCard(
                title: _answerFile?.path.split(Platform.pathSeparator).last ?? 'No file selected',
                subtitle: 'Select CSV, JSON, or TXT file',
                icon: Icons.description,
                onTap: _pickAnswerFile,
                isSelected: _answerFile != null,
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

              // Import button
              ElevatedButton(
                onPressed: (_pdfFile != null && _answerFile != null && !_isImporting)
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

  Future<void> _pickPdfFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result != null && result.files.single.path != null) {
      setState(() {
        _pdfFile = File(result.files.single.path!);
        _importStatus = null;
      });
    }
  }

  Future<void> _pickAnswerFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'json', 'txt'],
    );

    if (result != null && result.files.single.path != null) {
      setState(() {
        _answerFile = File(result.files.single.path!);
        _importStatus = null;
      });
    }
  }

  Future<void> _importQuestions() async {
    if (_pdfFile == null || _answerFile == null) return;

    setState(() {
      _isImporting = true;
      _importStatus = 'Parsing PDF...';
    });

    try {
      // Parse PDF
      final pdfParser = PdfParserService();
      final parsedQuestions = await pdfParser.parseQuestionsFromPdf(
        pdfFile: _pdfFile!,
        certificationType: _selectedCertType,
      );

      setState(() {
        _importStatus = 'Parsing answers...';
      });

      // Parse answers
      final answerMapper = AnswerMapperService();
      List<Map<String, dynamic>> answers;
      
      final extension = _answerFile!.path.split('.').last.toLowerCase();
      if (extension == 'csv') {
        answers = await answerMapper.mapAnswersFromCsv(_answerFile!);
      } else if (extension == 'json') {
        answers = await answerMapper.mapAnswersFromJson(_answerFile!);
      } else {
        answers = await answerMapper.mapAnswersFromTxt(_answerFile!);
      }

      setState(() {
        _importStatus = 'Merging data...';
      });

      // Merge questions with answers
      final completeQuestions = answerMapper.mergeQuestionsWithAnswers(
        questions: parsedQuestions,
        answers: answers,
      );

      setState(() {
        _importStatus = 'Saving to database...';
      });

      // Convert to QuestionModel and save
      final questionModels = completeQuestions.map((q) {
        return QuestionModel.fromJson(q);
      }).toList();

      final questionRepo = ref.read(questionRepositoryProvider);
      await questionRepo.saveQuestions(questionModels);

      setState(() {
        _importStatus = 'Success! Imported ${questionModels.length} questions.';
        _parsedQuestions = completeQuestions;
      });

      // Show success dialog
      if (!mounted) return;
      
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Import Successful'),
          content: Text(
            'Successfully imported ${questionModels.length} questions for $_selectedCertType',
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
