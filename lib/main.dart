import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'viewmodels/guard_viewmodel.dart';
import 'views/guard_selection_screen.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => GuardViewModel()),
      ],
      child: MaterialApp(
        title: 'Guard Check-In/Out System',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        home: GuardSelectionScreen(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
