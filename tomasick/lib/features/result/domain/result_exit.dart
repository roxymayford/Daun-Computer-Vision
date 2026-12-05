/// Exit reason returned by `SCR-04` (`ResultScreen`) (`T6.5`, `TC-34`).
enum ResultExit {
  /// User pressed back or closed the result; caller moves to Beranda (`SCR-12`).
  done,

  /// User pressed "Foto ulang"; caller stays on live camera (`SCR-02`).
  retake,
}
