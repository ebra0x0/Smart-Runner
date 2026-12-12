final List<String> distributorCodes = List<String>.unmodifiable(
  List.generate(66, (index) => 'X${(index + 1).toString().padLeft(2, '0')}'),
);

bool isValidDistributorCode(String? code) =>
    code != null && distributorCodes.contains(code);
