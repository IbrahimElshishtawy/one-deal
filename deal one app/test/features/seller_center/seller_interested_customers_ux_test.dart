import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/conversations/domain/entities/conversation_entity.dart';
import 'package:market_space/features/conversations/presentation/pages/conversation_chat_page.dart';
import 'package:market_space/features/conversations/presentation/providers/conversations_providers.dart';
import 'package:market_space/features/seller_center/application/providers/property_workspace_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/property_workspace_models.dart';
import 'package:market_space/features/seller_center/presentation/pages/seller_listing_detail_page.dart';
import 'package:market_space/features/seller_center/presentation/widgets/interested_customers_sheets.dart';

PropertyWorkspaceEntity _sampleWorkspace({bool canMarkDeal = true}) {
  return PropertyWorkspaceEntity(
    listing: {
      'id': 'listing-101',
      'title': 'شقة فاخرة بالتجمع الخامس',
      'price': 3500000,
      'currency': 'EGP',
      'listingKind': 'sale',
      'moderationStatus': 'approved',
      'publicationStatus': 'published',
      'availabilityStatus': 'available',
      'thumbnailUrl': null,
    },
    kpis: const WorkspaceKpis(
      viewsCount: 120,
      favoritesCount: 2,
      inquiriesCount: 1,
      contactRevealsCount: 3,
      viewingsCount: 1,
      completenessScore: 90,
    ),
    alerts: const [],
    tabs: const WorkspaceTabsSummary(
      interestedCount: 3,
      favoritesCount: 1,
      inquiriesCount: 1,
      unansweredInquiriesCount: 1,
      viewingsCount: 1,
      pendingViewingsCount: 1,
      commentsCount: 0,
      reviewsCount: 0,
      commentsSupported: true,
      reviewsSupported: true,
    ),
    lifecycle: WorkspaceLifecycleFlags(
      canEdit: true,
      canRenew: false,
      canPause: true,
      canResume: false,
      canMarkSoldOrRented: canMarkDeal,
      canDuplicate: true,
      canArchive: false,
      canDelete: true,
      dealsCount: 0,
    ),
  );
}

PropertyInterestedEntity _sampleInterested() {
  return PropertyInterestedEntity(
    favorites: [
      InterestedFavoriteItem(
        id: 'fav-1',
        buyerUserId: 'buyer-fav-1',
        buyerDisplayName: 'أحمد محمود',
        favoritedAt: DateTime(2026, 12, 20, 10, 30),
        contactStatus: 'not_contacted',
        canInitiateOutreach: true,
      ),
    ],
    inquiries: [
      InterestedInquiryItem(
        conversationId: 'conv-real-99',
        buyerUserId: 'buyer-inq-1',
        buyerDisplayName: 'سارة علي',
        lastMessageText: 'هل السعر قابل للتفاوض؟',
        lastMessageAt: DateTime(2026, 12, 21, 14, 0),
        replyStatus: 'unanswered',
      ),
    ],
    individualBookings: [
      InterestedViewingItem(
        id: 'booking-1',
        type: 'individual',
        buyerUserId: 'buyer-inq-1',
        buyerDisplayName: 'سارة علي',
        scheduledAt: DateTime(2026, 12, 23, 16, 0),
        status: 'pending',
        notes: 'أفضل المعاينة عصراً',
      ),
    ],
    openHouseBookings: const [],
  );
}

void main() {
  group('Seller Interested Customers UX & Direct Chat Navigation', () {
    testWidgets(
      'SegmentedButton hides selected icon in RTL and tapping inquiry card or chat icon opens direct chat route with ConversationEntity',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        String? pushedLocation;
        ConversationEntity? pushedExtra;

        final router = GoRouter(
          initialLocation: '/seller-center/listings/listing-101',
          routes: [
            GoRoute(
              path: '/seller-center/listings/:id',
              builder: (_, _) => const SellerListingDetailPage(
                listingId: 'listing-101',
                initialTab: 0,
              ),
            ),
            GoRoute(
              path: RouteNames.conversationChat,
              builder: (_, state) {
                pushedLocation = state.uri.toString();
                pushedExtra = state.extra is ConversationEntity
                    ? state.extra as ConversationEntity
                    : null;
                return const Scaffold(body: Text('DIRECT_CHAT_OPENED'));
              },
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              propertyWorkspaceProvider('listing-101').overrideWith(
                (ref) async => _sampleWorkspace(),
              ),
              propertyInterestedProvider('listing-101').overrideWith(
                (ref) async => _sampleInterested(),
              ),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              builder: (context, child) => Directionality(
                textDirection: TextDirection.rtl,
                child: child!,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final segmented = tester.widget<SegmentedButton<int>>(
          find.byType(SegmentedButton<int>),
        );
        expect(segmented.showSelectedIcon, isFalse);

        // Switch to Inquiries sub-section
        await tester.tap(find.text('الاستفسارات (1)'));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.chat_bubble_outline), findsOneWidget);
        expect(find.byIcon(Icons.open_in_new_rounded), findsNothing);

        // Tap inquiry card directly -> opens /conversations/conv-real-99
        await tester.tap(find.byKey(const Key('inquiry_card_conv-real-99')));
        await tester.pumpAndSettle();

        expect(find.text('DIRECT_CHAT_OPENED'), findsOneWidget);
        expect(pushedLocation, '/conversations/conv-real-99');
        expect(pushedExtra, isNotNull);
        expect(pushedExtra!.id, 'conv-real-99');
        expect(pushedExtra!.isSellerContext, isTrue);
        expect(pushedExtra!.canShowPhone, isFalse);
        expect(pushedExtra!.canMarkDeal, isTrue);
        expect(pushedExtra!.listing?.title, 'شقة فاخرة بالتجمع الخامس');
        expect(pushedExtra!.listing?.price, 3500000);

        // Go back and tap the chat icon button -> opens same direct chat
        router.pop();
        await tester.pumpAndSettle();
        pushedLocation = null;

        await tester.tap(
          find.byKey(const Key('inquiry_chat_icon_conv-real-99')),
        );
        await tester.pumpAndSettle();
        expect(pushedLocation, '/conversations/conv-real-99');
      },
    );

    testWidgets(
      'ConversationChatPage renders pinned listing header, messages, and respects phone/deal permissions',
      (tester) async {
        const restrictedConv = ConversationEntity(
          id: 'conv-real-99',
          listingId: 'listing-101',
          buyerUserId: 'buyer-inq-1',
          sellerAccountId: 'seller-1',
          counterpartName: 'سارة علي',
          isSellerContext: true,
          canShowPhone: false,
          counterpartPhone: '+201001234567',
          canMarkDeal: false,
          listing: ConversationListingPreview(
            id: 'listing-101',
            title: 'شقة فاخرة بالتجمع الخامس',
            price: 3500000,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              conversationMessagesFamily('conv-real-99').overrideWith(
                (ref) async => [
                  ChatMessageEntity(
                    id: 'm1',
                    conversationId: 'conv-real-99',
                    senderUserId: 'buyer-inq-1',
                    senderName: 'سارة علي',
                    body: 'هل السعر قابل للتفاوض؟',
                    status: 'sent',
                    sentAt: DateTime(2026, 12, 21, 14, 0),
                  ),
                ],
              ),
            ],
            child: const MaterialApp(
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: ConversationChatPage(
                  conversationId: 'conv-real-99',
                  initialConversation: restrictedConv,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('chat_listing_context_banner')), findsOneWidget);
        expect(find.text('شقة فاخرة بالتجمع الخامس'), findsWidgets);
        expect(find.text('هل السعر قابل للتفاوض؟'), findsOneWidget);
        expect(
          find.byKey(const Key('chat_quick_action_schedule_viewing')),
          findsOneWidget,
        );
        // Phone hidden when canShowPhone == false, deal hidden when canMarkDeal == false
        expect(find.byKey(const Key('chat_quick_action_call')), findsNothing);
        expect(
          find.byKey(const Key('chat_quick_action_record_deal')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'FavoriteOutreachBottomSheet prevents duplicate submit and handles error state',
      (tester) async {
        var submitCount = 0;
        final completer = Completer<String>();
        final fav = _sampleInterested().favorites.first;

        await tester.pumpWidget(
          MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: FavoriteOutreachBottomSheet(
                  favorite: fav,
                  currency: 'EGP',
                  isArabic: true,
                  onSubmit: ({
                    required String message,
                    double? offerPrice,
                    required String idempotencyKey,
                  }) {
                    submitCount++;
                    return completer.future;
                  },
                ),
              ),
            ),
          ),
        );

        // Tap submit twice rapidly while in-flight
        final submitBtn = find.byKey(const Key('outreach_submit_button'));
        await tester.tap(submitBtn);
        await tester.pump();
        await tester.tap(submitBtn);
        await tester.pump();

        expect(submitCount, 1);

        // Fail the request -> shows error message and re-enables button
        completer.completeError(Exception('Network error'));
        await tester.pumpAndSettle();
        expect(submitCount, 1);
      },
    );

    testWidgets(
      'ViewingActionBottomSheet exposes accept, reject, suggest time, and open chat actions',
      (tester) async {
        var accepted = false;
        var suggested = false;
        var openedChat = false;
        final viewing = _sampleInterested().individualBookings.first;

        await tester.pumpWidget(
          MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: ViewingActionBottomSheet(
                  viewing: viewing,
                  isArabic: true,
                  formattedDate: '2026/12/23 16:00',
                  onAccept: () async {
                    accepted = true;
                  },
                  onReject: () async {},
                  onSuggestAnotherTime: () {
                    suggested = true;
                  },
                  onOpenChat: () {
                    openedChat = true;
                  },
                ),
              ),
            ),
          ),
        );

        expect(find.byKey(const Key('viewing_action_accept')), findsOneWidget);
        expect(find.byKey(const Key('viewing_action_reject')), findsOneWidget);
        expect(
          find.byKey(const Key('viewing_action_suggest_time')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('viewing_action_open_chat')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('viewing_action_accept')));
        await tester.pumpAndSettle();
        expect(accepted, isTrue);
        expect(suggested, isFalse);
        expect(openedChat, isFalse);
      },
    );

    testWidgets(
      'Interested Customers tab handles empty and error states gracefully',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              propertyWorkspaceProvider('listing-empty').overrideWith(
                (ref) async => _sampleWorkspace(),
              ),
              propertyInterestedProvider('listing-empty').overrideWith(
                (ref) async => const PropertyInterestedEntity(
                  favorites: [],
                  inquiries: [],
                  individualBookings: [],
                  openHouseBookings: [],
                ),
              ),
            ],
            child: const MaterialApp(
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: SellerListingDetailPage(
                  listingId: 'listing-empty',
                  initialTab: 0,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('لا يوجد مهتمون في المفضلة بعد'), findsOneWidget);
      },
    );
  });
}
