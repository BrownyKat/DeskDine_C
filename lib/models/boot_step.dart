enum BootStepState {
  pending,
  loading,
  done,
  error,
}

class BootStep {
  const BootStep({
    required this.label,
    required this.state,
    this.detail,
  });

  final String label;
  final BootStepState state;
  final String? detail;

  BootStep copyWith({
    String? label,
    BootStepState? state,
    String? detail,
  }) {
    return BootStep(
      label: label ?? this.label,
      state: state ?? this.state,
      detail: detail ?? this.detail,
    );
  }
}
