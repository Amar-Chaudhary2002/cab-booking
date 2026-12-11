import 'package:get_it/get_it.dart';

import '../../../core/network/api_client.dart';
import '../../../features/authentication/domain/repositories/auth_repository.dart';
import '../../../features/driver/data/datasources/driver_remote_data_source.dart';
import '../../../features/driver/data/repositories/driver_repository_impl.dart';
import '../../../features/driver/domain/entities/driver_options.dart';
import '../../../features/driver/domain/repositories/driver_repository.dart';
import '../../../features/driver/presentation/cubit/document_upload_cubit.dart';
import '../../../features/driver/presentation/cubit/driver_dashboard_cubit.dart';
import '../../../features/driver/presentation/cubit/driver_register_cubit.dart';
import '../../../features/driver/presentation/cubit/vehicle_register_cubit.dart';

void registerDriverModule(GetIt sl) {
  sl
    ..registerLazySingleton(() => DriverRemoteDataSource(sl<ApiClient>()))
    ..registerLazySingleton<DriverRepository>(
      () => DriverRepositoryImpl(sl<DriverRemoteDataSource>()),
    )
    // Session-scoped, owned by the app widget.
    ..registerFactory(DriverDashboardCubit.new)
    // Screen-scoped.
    ..registerFactory(
      () => DriverRegisterCubit(
        driverRepository: sl<DriverRepository>(),
        authRepository: sl<AuthRepository>(),
      ),
    )
    ..registerFactoryParam<DocumentUploadCubit, DocumentTypeOption?, void>(
      (type, _) =>
          DocumentUploadCubit(sl<DriverRepository>(), initialType: type),
    )
    ..registerFactory(() => VehicleRegisterCubit(sl<DriverRepository>()));
}
