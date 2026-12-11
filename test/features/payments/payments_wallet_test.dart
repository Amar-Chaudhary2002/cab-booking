import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/core/error/failures.dart';
import 'package:ryvo_passenger/core/mock/mock_api_simulator.dart';
import 'package:ryvo_passenger/core/mock/mock_commerce_server.dart';
import 'package:ryvo_passenger/core/state/state_status.dart';
import 'package:ryvo_passenger/features/payments/domain/entities/payment_method.dart';
import 'package:ryvo_passenger/features/payments/domain/usecases/payment_usecases.dart';
import 'package:ryvo_passenger/features/payments/presentation/cubit/payment_methods_cubit.dart';
import 'package:ryvo_passenger/features/wallet/domain/usecases/wallet_usecases.dart';
import 'package:ryvo_passenger/features/wallet/presentation/cubit/wallet_cubit.dart';
import 'package:ryvo_passenger/shared/enums/app_enums.dart';

import '../../helpers/auth_helpers.dart';
import '../../helpers/test_app.dart';

void main() {
  setUp(() async {
    await setUpTestDependencies();
    await signIn();
  });
  tearDown(sl.reset);

  group('payment validation', () {
    test('UPI IDs must look like name@bank', () {
      expect(AddUpiMethod.validate('aarav@okbank'), isNull);
      expect(AddUpiMethod.validate('aarav'), isNotNull);
      expect(AddUpiMethod.validate(''), isNotNull);
    });

    test('cards need exactly four digits and a brand', () async {
      expect(AddCardMethod.validateLast4('4242'), isNull);
      expect(AddCardMethod.validateLast4('42a2'), isNotNull);
      expect(AddCardMethod.validateLast4('42424'), isNotNull);
      final noBrand = await sl<AddCardMethod>()(
        const AddCardParams(brand: null, last4: '1234'),
      );
      expect(noBrand.failureOrNull, isA<ValidationFailure>());
    });

    test('top-up amounts are whole rupees between ₹10 and ₹10,000', () {
      expect(AddMoneyToWallet.validateAmount(500), isNull);
      expect(AddMoneyToWallet.validateAmount(5), isNotNull);
      expect(AddMoneyToWallet.validateAmount(10001), isNotNull);
      expect(AddMoneyToWallet.validateAmount(99.5), isNotNull);
      expect(AddMoneyToWallet.validateAmount(null), isNotNull);
    });
  });

  group('PaymentMethodsCubit', () {
    late PaymentMethodsCubit cubit;
    setUp(() => cubit = sl<PaymentMethodsCubit>());
    tearDown(() => cubit.close());

    test('loads the demo methods with the default selected', () async {
      await cubit.load();
      expect(cubit.state.status, StateStatus.success);
      expect(
        cubit.state.methods.map((m) => m.type),
        containsAll(PaymentMethodType.values),
      );
      expect(cubit.state.selected!.isDefault, isTrue);
      expect(cubit.state.walletBalance, 284);
      // Only UPI and cards can fund the wallet.
      expect(
        cubit.state.topUpMethods.every(
          (m) =>
              m.type == PaymentMethodType.upi ||
              m.type == PaymentMethodType.card,
        ),
        isTrue,
      );
    });

    test('adding a UPI ID selects it; duplicates are refused', () async {
      await cubit.load();
      expect(await cubit.addUpi('aarav.s@okaxis'), isNull);
      expect(cubit.state.selected!.detail, contains('aarav.s@okaxis'));

      final duplicate = await cubit.addUpi('aarav.s@okaxis');
      expect(duplicate, isA<BusinessFailure>());
    });

    test('adding a demo card stores only brand and last four', () async {
      await cubit.load();
      final failure = await cubit.addCard(
        const AddCardParams(brand: CardBrand.rupay, last4: '9876'),
      );
      expect(failure, isNull);
      final card = cubit.state.selected!;
      expect(card.type, PaymentMethodType.card);
      expect(card.detail, '•••• 9876');
    });

    test('a load failure is reported', () async {
      sl<MockApiSimulator>().failNext(MockFault.network);
      await cubit.load();
      expect(cubit.state.status, StateStatus.failure);
      expect(cubit.state.errorMessage, isNotNull);
    });
  });

  group('WalletCubit', () {
    late WalletCubit cubit;
    setUp(() => cubit = sl<WalletCubit>());
    tearDown(() => cubit.close());

    test('shows balance and the seeded history', () async {
      await cubit.load();
      expect(cubit.state.status, StateStatus.success);
      expect(cubit.state.balance!.amount, 284);
      expect(cubit.state.transactions, isNotEmpty);
    });

    test('filters credits and debits', () async {
      await cubit.load();
      await cubit.filterChanged(TransactionType.debit);
      expect(cubit.state.transactions, isNotEmpty);
      expect(cubit.state.transactions.every((t) => !t.isCredit), isTrue);

      await cubit.filterChanged(TransactionType.credit);
      expect(cubit.state.transactions.every((t) => t.isCredit), isTrue);
    });

    test('adding money credits the wallet and lists the top-up', () async {
      await cubit.load();
      final upi = (await sl<GetPaymentMethods>()()).valueOrNull!.firstWhere(
        (m) => m.type == PaymentMethodType.upi,
      );
      final failure = await cubit.addMoney(
        amount: 500,
        paymentMethodId: upi.id,
      );
      expect(failure, isNull);
      expect(cubit.state.balance!.amount, 784);
      expect(cubit.state.transactions.first.isCredit, isTrue);
      expect(cubit.state.transactions.first.amount, 500);
    });

    test('top-ups cannot come from cash or the wallet itself', () async {
      await cubit.load();
      final cash = (await sl<GetPaymentMethods>()()).valueOrNull!.firstWhere(
        (m) => m.type == PaymentMethodType.cash,
      );
      final failure = await cubit.addMoney(
        amount: 500,
        paymentMethodId: cash.id,
      );
      expect(failure, isA<ValidationFailure>());
      expect(cubit.state.balance!.amount, 284);
    });

    test('new users get a ₹100 welcome credit and cash by default', () {
      final commerce = sl<MockCommerceServer>();
      expect(commerce.balanceOf('usr_brand_new'), 100);
      final methods = commerce.methods('usr_brand_new');
      expect(methods.map((m) => m['type']), ['cash', 'wallet']);
      expect(methods.first['is_default'], isTrue);
    });
  });
}
