import '../../../core/detection/class_ids.dart';

/// Feedback label when the photographed object is not a tomato leaf (`FR-19`).
const String feedbackLabelNotTomato = 'not_tomato';

/// Feedback label when the user does not know the true class (`FR-19`).
const String feedbackLabelUnknown = 'unknown';

/// Maximum note length allowed on `feedback.note` (`DATA-MODEL.md` §1.3).
const int feedbackNoteMaxLength = 500;

/// All allowed `feedback.correct_label` values (`DATA-MODEL.md` §1.3).
const List<String> allFeedbackLabels = <String>[
  ...canonicalClassIds,
  feedbackLabelNotTomato,
  feedbackLabelUnknown,
];

/// Returns `true` when [label] is one of the 12 valid `feedback.correct_label` values.
bool isValidFeedbackLabel(String label) => allFeedbackLabels.contains(label);
