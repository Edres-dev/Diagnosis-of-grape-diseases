import 'dart:io' as io;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'package:flutter_application_55555/core/error/failures.dart';
import 'package:flutter_application_55555/features/diagnosis/domain/entities/diagnosis_result.dart';
import 'package:flutter_application_55555/features/diagnosis/domain/usecases/diagnose.dart';

part 'diagnosis_screen_state.dart';

class DiagnosisScreenCubit extends Cubit<DiagnosisScreenState> {
  final Diagnose _diagnose;
  final ImagePicker _picker;

  DiagnosisScreenCubit(this._diagnose, {ImagePicker? picker})
    : _picker = picker ?? ImagePicker(),
      super(DiagnosisScreenState.initial());

  Future<void> pickImage(
    ImageSource source, {
    required void Function(String message) onError,
  }) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 85);
      if (picked != null) {
        emit(state.copyWith(pickedFile: picked, resultMessage: null));
      }
    } catch (_) {
      // Keep picker errors user-friendly and avoid exposing raw platform details.
      onError('فشل في اختيار الصورة');
    }
  }

  void clearPickedImage() {
    emit(
      state.copyWith(pickedFile: null, resultMessage: null, errorMessage: null),
    );
  }

  Future<void> uploadImage({
    required void Function(String message) onError,
    required void Function(DiagnosisResult result, String imagePath) onSuccess,
  }) async {
    if (state.pickedFile == null) return;

    HapticFeedback.mediumImpact();

    emit(
      state.copyWith(
        isUploading: true,
        resultMessage: null,
        errorMessage: null,
      ),
    );

    try {
      final file = io.File(state.pickedFile!.path);

      final either = await _diagnose.call(file);

      either.fold(
        (failure) {
          onError(_mapFailureToMessage(failure));
        },
        (result) {
          // Never show raw backend message directly; map status to a fixed Arabic message.
          final mappedMessage = _mapBackendStatusToMessage(result.status);
          if (mappedMessage != null) {
            onError(mappedMessage);
            return;
          }
          onSuccess(result, file.path);
        },
      );
    } finally {
      emit(state.copyWith(isUploading: false));
    }
  }

  String _mapFailureToMessage(Failure failure) {
    if (failure is InvalidImageFailure) {
      return 'الصورة ليست ورقة عنب';
    }
    if (failure is NetworkFailure) {
      return 'تحقق من اتصال الإنترنت';
    }
    if (failure is TimeoutFailure) {
      return 'انتهى وقت الانتظار. تحقق من الاتصال بالإنترنت';
    }
    return 'حدث خطأ، حاول مرة أخرى';
  }

  String? _mapBackendStatusToMessage(String? status) {
    final normalized = (status ?? '').trim().toLowerCase();
    switch (normalized) {
      case 'ok':
      case 'disease_detected':
        return null;
      case 'not_grape':
        return 'الصورة ليست ورقة عنب';
      case 'unknown_disease':
        return  'لم يتم التعرف على أحد الامراض التالية: البياض الدقيقي، البياض الزغبي، العفن الاسود';
      case 'error':
        return 'حدث خطأ، حاول مرة أخرى';
      default:
        return 'حدث خطأ، حاول مرة أخرى';
    }
  }
}
