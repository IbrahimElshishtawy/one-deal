import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/automotive_comparison_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/automotive_conversations_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/automotive_favorites_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/automotive_history_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/car_inquiries_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/maintenance_invoices_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/vehicle_appointments_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/vehicle_documents_vault_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/vehicle_inspections_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/pages/warranty_and_repairs_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/providers/automotive_ecosystem_providers.dart';

Widget _wrap(Widget child, List<Override> overrides) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      locale: const Locale('en'),
      home: child,
    ),
  );
}

void main() {
  testWidgets('AutomotiveFavoritesPage renders favorites and status badge',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AutomotiveFavoritesPage(),
        [
          automotiveFavoritesProvider('all').overrideWith(
            (_) async => {
              'items': [
                {
                  'id': 'f1',
                  'listingId': 'l1',
                  'title': 'BMW 320i 2024',
                  'price': 2100000,
                  'currency': 'EGP',
                  'availabilityStatus': 'AVAILABLE',
                },
              ],
              'collections': [],
            },
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('BMW 320i 2024'), findsOneWidget);
    expect(find.text('AVAILABLE'), findsOneWidget);
  });

  testWidgets('AutomotiveComparisonPage renders spec matrix and diff filter',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AutomotiveComparisonPage(),
        [
          automotiveComparisonProvider.overrideWith(
            (_) async => {
              'maxCars': 4,
              'differences': ['price'],
              'specsOrder': ['price', 'year'],
              'items': [
                {
                  'listingId': 'l1',
                  'title': 'Corolla 2024',
                  'specs': {'price': 1400000, 'year': 2024},
                },
                {
                  'listingId': 'l2',
                  'title': 'Civic 2024',
                  'specs': {'price': 1650000, 'year': 2024},
                },
              ],
            },
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Corolla 2024'), findsOneWidget);
    expect(find.text('Civic 2024'), findsOneWidget);
    expect(find.text('Diffs Only'), findsOneWidget);
  });

  testWidgets('AutomotiveHistoryPage renders search and view history tabs',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AutomotiveHistoryPage(),
        [
          automotiveSearchHistoryProvider.overrideWith(
            (_) async => {
              'items': [
                {'id': 's1', 'queryText': 'Mercedes C200', 'createdAt': '2026-12-29'},
              ],
            },
          ),
          automotiveViewHistoryProvider.overrideWith(
            (_) async => {'items': []},
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mercedes C200'), findsOneWidget);
  });

  testWidgets('AutomotiveConversationsPage renders Unified Chat context list',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AutomotiveConversationsPage(),
        [
          automotiveConversationsProvider('all').overrideWith(
            (_) async => {
              'items': [
                {
                  'conversationId': 'c1',
                  'listingTitle': 'Audi A4 2023',
                  'lastMessagePreview': 'Is it still available?',
                  'unreadCount': 2,
                },
              ],
            },
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Audi A4 2023'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('CarInquiriesPage renders inquiry with Convert to Deal action',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const CarInquiriesPage(),
        [
          automotiveInquiriesProvider(null).overrideWith(
            (_) async => {
              'items': [
                {
                  'id': 'inq1',
                  'subject': 'Price negotiation',
                  'question': 'Can we do 1.3M?',
                  'status': 'REPLIED',
                  'conversationId': 'c1',
                },
              ],
            },
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Price negotiation'), findsOneWidget);
    expect(find.text('Convert to Deal'), findsOneWidget);
  });

  testWidgets('VehicleInspectionsPage renders report score and Request FAB',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const VehicleInspectionsPage(),
        [
          automotiveInspectionsProvider(null).overrideWith(
            (_) async => {
              'items': [
                {
                  'id': 'insp1',
                  'centerName': 'ProCheck Cairo',
                  'status': 'COMPLETED',
                  'inspectionType': 'COMPREHENSIVE',
                  'report': {
                    'overallScore': 94,
                    'overallSummary': 'Clean chassis and engine',
                  },
                },
              ],
            },
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ProCheck Cairo'), findsOneWidget);
    expect(find.text('Request Inspection'), findsOneWidget);
  });

  testWidgets('VehicleAppointmentsPage renders Complete & Rate and Reschedule',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const VehicleAppointmentsPage(),
        [
          automotiveAppointmentsProvider(null).overrideWith(
            (_) async => {
              'items': [
                {
                  'id': 'appt1',
                  'reference': 'VIEW-101',
                  'status': 'UPCOMING',
                  'scheduledAt': '2026-12-31T14:00:00Z',
                },
              ],
            },
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('VIEW-101'), findsOneWidget);
    expect(find.text('Complete & Rate'), findsOneWidget);
    expect(find.text('Reschedule'), findsOneWidget);
  });

  testWidgets('VehicleDocumentsVaultPage renders Secure Open and Shareable toggle',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const VehicleDocumentsVaultPage(),
        [
          automotiveVaultDocumentsProvider(null).overrideWith(
            (_) async => {
              'items': [
                {
                  'id': 'doc1',
                  'title': 'Car License 2026',
                  'documentType': 'LICENSE',
                  'expiryAlert': 'EXPIRING_SOON',
                  'isShareable': false,
                },
              ],
            },
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Car License 2026'), findsOneWidget);
    expect(find.text('Secure Open'), findsOneWidget);
    expect(find.text('EXPIRING_SOON'), findsOneWidget);
  });

  testWidgets('WarrantyAndRepairsPage renders warranties', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const WarrantyAndRepairsPage(),
        [
          automotiveWarrantiesProvider.overrideWith(
            (_) async => {
              'items': [
                {
                  'id': 'w1',
                  'title': '3-Year Factory Warranty',
                  'providerName': 'BMW Egypt',
                  'warrantyType': 'ORIGINAL_VEHICLE',
                  'coverageScope': 'Powertrain',
                  'expiryAlert': 'ACTIVE',
                },
              ],
            },
          ),
          automotiveWarrantyClaimsProvider.overrideWith((_) async => {'items': []}),
          automotiveRepairHistoryProvider.overrideWith((_) async => {'items': []}),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3-Year Factory Warranty'), findsOneWidget);
  });

  testWidgets('MaintenanceInvoicesPage renders invoices', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const MaintenanceInvoicesPage(),
        [
          automotiveInvoicesProvider(null).overrideWith(
            (_) async => {
              'items': [
                {
                  'id': 'inv1',
                  'invoiceNumber': 'MINV-500',
                  'status': 'ISSUED',
                  'totalAmount': 4500,
                  'currency': 'EGP',
                },
              ],
            },
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('MINV-500'), findsOneWidget);
  });
}
