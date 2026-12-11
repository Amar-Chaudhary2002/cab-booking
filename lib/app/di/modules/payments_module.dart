import 'package:get_it/get_it.dart';

import '../../../core/mock/mock_api_simulator.dart';
import '../../../core/mock/mock_commerce_server.dart';
import '../../../core/mock/mock_ride_server.dart';
import '../../../core/mock/mock_session.dart';
import '../../../features/payments/data/datasources/payment_data_source.dart';
import '../../../features/payments/data/datasources/payment_mock_data_source.dart';
import '../../../features/payments/data/repositories/payment_repository_impl.dart';
import '../../../features/payments/domain/repositories/payment_repository.dart';
import '../../../features/payments/domain/usecases/payment_usecases.dart';
import '../../../features/payments/presentation/cubit/payment_methods_cubit.dart';
import '../../../features/wallet/data/datasources/wallet_data_source.dart';
import '../../../features/wallet/data/datasources/wallet_mock_data_source.dart';
import '../../../features/wallet/data/repositories/wallet_repository_impl.dart';
import '../../../features/wallet/domain/repositories/wallet_repository.dart';
import '../../../features/wallet/domain/usecases/wallet_usecases.dart';
import '../../../features/wallet/presentation/cubit/wallet_cubit.dart';

/// Payments and wallet.
void registerPaymentsModule(GetIt sl) {
  sl
    ..registerLazySingleton<PaymentDataSource>(
      () => PaymentMockDataSource(
        simulator: sl<MockApiSimulator>(),
        session: sl<MockSession>(),
        commerce: sl<MockCommerceServer>(),
        rides: sl<MockRideServer>(),
      ),
    )
    ..registerLazySingleton<PaymentRepository>(
      () => PaymentRepositoryImpl(sl<PaymentDataSource>()),
    )
    ..registerLazySingleton(() => GetPaymentMethods(sl<PaymentRepository>()))
    ..registerLazySingleton(() => AddUpiMethod(sl<PaymentRepository>()))
    ..registerLazySingleton(() => AddCardMethod(sl<PaymentRepository>()))
    ..registerLazySingleton(() => PayForRide(sl<PaymentRepository>()))
    ..registerLazySingleton<WalletDataSource>(
      () => WalletMockDataSource(
        simulator: sl<MockApiSimulator>(),
        session: sl<MockSession>(),
        commerce: sl<MockCommerceServer>(),
      ),
    )
    ..registerLazySingleton<WalletRepository>(
      () => WalletRepositoryImpl(sl<WalletDataSource>()),
    )
    ..registerLazySingleton(() => GetWalletBalance(sl<WalletRepository>()))
    ..registerLazySingleton(() => GetWalletTransactions(sl<WalletRepository>()))
    ..registerLazySingleton(() => AddMoneyToWallet(sl<WalletRepository>()))
    // Session-scoped, owned by the app widget.
    ..registerFactory(
      () => PaymentMethodsCubit(
        getPaymentMethods: sl<GetPaymentMethods>(),
        addUpiMethod: sl<AddUpiMethod>(),
        addCardMethod: sl<AddCardMethod>(),
        getWalletBalance: sl<GetWalletBalance>(),
      ),
    )
    ..registerFactory(
      () => WalletCubit(
        getBalance: sl<GetWalletBalance>(),
        getTransactions: sl<GetWalletTransactions>(),
        addMoney: sl<AddMoneyToWallet>(),
      ),
    );
}
