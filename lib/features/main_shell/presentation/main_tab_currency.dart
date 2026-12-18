import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../home/presentation/widgets/banana_ticket_bottom_sheet.dart';

void openMainTabBananaSheet(BuildContext context) {
  showBananaTicketBottomSheet(context);
}

void openMainTabSeedSheet(BuildContext context) {
  GoRouter.of(context).push('/gem-shop');
}
