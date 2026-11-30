import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/ft_card.dart';
import '../data/meal_photo_scanner_service.dart';

class PlatePhotoScannerSheet extends StatefulWidget {
  const PlatePhotoScannerSheet({super.key});

  @override
  State<PlatePhotoScannerSheet> createState() => _PlatePhotoScannerSheetState();
}

class _PlatePhotoScannerSheetState extends State<PlatePhotoScannerSheet> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _notesController = TextEditingController();

  Uint8List? _imageBytes;
  String _mimeType = 'image/jpeg';
  ScannedMealEstimate? _estimate;
  bool _isAnalyzing = false;
  String? _errorText;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxHeight: 512,
        maxWidth: 512,
        imageQuality: 55,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final lowerName = picked.name.toLowerCase();
      final mime = lowerName.endsWith('.png')
          ? 'image/png'
          : lowerName.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';

      setState(() {
        _imageBytes = bytes;
        _mimeType = mime;
        _estimate = null;
        _errorText = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText =
            'Could not access ${source == ImageSource.camera ? 'camera' : 'photo picker'}: $e';
      });
    }
  }

  Future<void> _analyzePlate() async {
    final bytes = _imageBytes;
    if (bytes == null || _isAnalyzing) return;

    setState(() {
      _isAnalyzing = true;
      _errorText = null;
    });

    try {
      final result = await MealPhotoScannerService.analyzeBytes(
        bytes: bytes,
        mimeType: _mimeType,
        mealContext: _notesController.text,
      );
      if (!mounted) return;
      setState(() {
        _estimate = result;
        _isAnalyzing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isAnalyzing = false;
        _errorText = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.cardBorder,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.photo_camera_back_rounded,
                color: AppColors.primaryAccent,
              ),
              const SizedBox(width: 8),
              Text(
                'Plate / Meal Photo Scan (Gemini)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Image Preview Area
          Container(
            height: 190,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: _imageBytes != null
                ? Image.memory(_imageBytes!, fit: BoxFit.cover)
                : const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Select a meal or plate photo to estimate calories & macros.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Photo / File'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: const Text('Camera'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          TextField(
            controller: _notesController,
            decoration: InputDecoration(
              hintText: 'Optional note (e.g., 1 cup rice, grilled chicken)',
              isDense: true,
              filled: true,
              fillColor: AppColors.cardBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: (_imageBytes == null || _isAnalyzing)
                  ? null
                  : _analyzePlate,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryAccent,
                foregroundColor: AppColors.onPrimaryAccent,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: _isAnalyzing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome_rounded),
              label: Text(
                _isAnalyzing ? 'Analyzing Plate...' : 'Estimate Macros',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),

          if (_errorText != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorText!,
              style: const TextStyle(color: AppColors.error, fontSize: 12.5),
            ),
          ],

          if (_estimate != null) ...[
            const SizedBox(height: 14),
            FtCard(
              backgroundColor: AppColors.cardBackground,
              borderColor: AppColors.primaryAccent.withValues(alpha: 0.4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _estimate!.foodName,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_estimate!.calories.toStringAsFixed(0)} kcal • ${_estimate!.proteinG.toStringAsFixed(1)}g P • ${_estimate!.carbsG.toStringAsFixed(1)}g C • ${_estimate!.fatG.toStringAsFixed(1)}g F',
                    style: const TextStyle(
                      color: AppColors.primaryAccent,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  if (_estimate!.breakdown.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      _estimate!.breakdown,
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(_estimate),
                      child: const Text('Use Estimate in Form'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}