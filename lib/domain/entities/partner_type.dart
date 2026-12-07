enum PartnerType {
  driver,
  mechanic;

  String get title {
    switch (this) {
      case PartnerType.driver:
        return "I'M A DRIVER";
      case PartnerType.mechanic:
        return "I'M A MECHANIC";
    }
  }

  String get subtitle {
    switch (this) {
      case PartnerType.driver:
        return 'Provide professional driver services';
      case PartnerType.mechanic:
        return 'Provide professional car repair services';
    }
  }

  List<String> get featureLines {
    switch (this) {
      case PartnerType.driver:
        return const [
          'One Way • Round Trip • Hourly • Daily',
          'Outstation • Event • Corporate',
        ];
      case PartnerType.mechanic:
        return const [
          'General Service • Breakdown • Diagnostics',
          'Repairs • AC Service • Tyre • Battery & More',
        ];
    }
  }
}
