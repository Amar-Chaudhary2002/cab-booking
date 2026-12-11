import 'package:get_it/get_it.dart';

import '../../../core/network/api_client.dart';
import '../../../features/admin/data/datasources/admin_remote_data_source.dart';
import '../../../features/admin/data/repositories/admin_repository_impl.dart';
import '../../../features/admin/domain/repositories/admin_repository.dart';
import '../../../features/admin/presentation/cubit/admin_documents_cubit.dart';
import '../../../features/admin/presentation/cubit/admin_drivers_cubit.dart';
import '../../../features/admin/presentation/cubit/admin_vehicles_cubit.dart';

void registerAdminModule(GetIt sl) {
  sl
    ..registerLazySingleton(() => AdminRemoteDataSource(sl<ApiClient>()))
    ..registerLazySingleton<AdminRepository>(
      () => AdminRepositoryImpl(sl<AdminRemoteDataSource>()),
    )
    // Screen-scoped: one per admin tab.
    ..registerFactory(() => AdminDriversCubit(sl<AdminRepository>()))
    ..registerFactory(() => AdminDocumentsCubit(sl<AdminRepository>()))
    ..registerFactory(() => AdminVehiclesCubit(sl<AdminRepository>()));
}
