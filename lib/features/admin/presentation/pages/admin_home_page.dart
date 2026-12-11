import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/injection.dart';
import '../../../authentication/presentation/widgets/logout_button.dart';
import '../cubit/admin_documents_cubit.dart';
import '../cubit/admin_drivers_cubit.dart';
import '../cubit/admin_vehicles_cubit.dart';
import 'admin_documents_page.dart';
import 'admin_drivers_page.dart';
import 'admin_vehicles_page.dart';

/// Admin section: review drivers, documents and vehicles.
class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  int _tab = 0;

  static const _titles = ['Drivers', 'Documents', 'Vehicles'];

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<AdminDriversCubit>()..load()),
        BlocProvider(create: (_) => sl<AdminDocumentsCubit>()..load()),
        BlocProvider(create: (_) => sl<AdminVehiclesCubit>()..load()),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: Text('Admin · ${_titles[_tab]}'),
          actions: const [LogoutButton()],
        ),
        body: IndexedStack(
          index: _tab,
          children: const [
            AdminDriversPage(),
            AdminDocumentsPage(),
            AdminVehiclesPage(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.badge_outlined),
              selectedIcon: Icon(Icons.badge_rounded),
              label: 'Drivers',
            ),
            NavigationDestination(
              icon: Icon(Icons.description_outlined),
              selectedIcon: Icon(Icons.description_rounded),
              label: 'Documents',
            ),
            NavigationDestination(
              icon: Icon(Icons.directions_car_outlined),
              selectedIcon: Icon(Icons.directions_car_rounded),
              label: 'Vehicles',
            ),
          ],
        ),
      ),
    );
  }
}
