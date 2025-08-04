import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/guard_viewmodel.dart';
import '../models/guard.dart';
import 'camera_screen.dart';
import 'registration_screen.dart';
import 'debug_screen.dart';
import 'welcome_screen.dart'; // Import WelcomeScreen
import '../widgets/status_indicator.dart'; // Import StatusIndicator

class GuardSelectionScreen extends StatefulWidget {
  @override
  _GuardSelectionScreenState createState() => _GuardSelectionScreenState();
}

class _GuardSelectionScreenState extends State<GuardSelectionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GuardViewModel>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Guard Check-In/Out System'),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(Icons.bug_report),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => DebugScreen()),
              );
            },
            tooltip: 'Debug Manual Data',
          ),
        ],
      ),
      body: Consumer<GuardViewModel>(
        builder: (context, viewModel, child) {
          if (viewModel.isLoading) {
            return Center(child: CircularProgressIndicator());
          }

          if (viewModel.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error, size: 64, color: Colors.red),
                  SizedBox(height: 16),
                  Text(
                    viewModel.error!,
                    style: TextStyle(color: Colors.red, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => viewModel.initialize(),
                    child: Text('Retry'),
                  ),
                ],
              ),
            );
          }

          return Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Add status indicator
                StatusIndicator(
                  isOnline: true,
                  deviceId: viewModel.deviceId ?? "Unknown",
                  guardsCount: viewModel.guards.length,
                ),

                Text(
                  'Select Guard:',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 16),
                Expanded(
                  child: viewModel.guards.isEmpty
                      ? _buildEmptyState()
                      : _buildGuardsList(viewModel),
                ),
                SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _navigateToRegistration(context),
                    icon: Icon(Icons.person_add),
                    label: Text('Register New Guard'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'No guards registered on this device',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          Text(
            'Register your first guard to get started\nwith face recognition attendance tracking',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _showWelcomeScreen(context),
            icon: Icon(Icons.info_outline),
            label: Text('Learn More'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue[100],
              foregroundColor: Colors.blue[700],
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuardsList(GuardViewModel viewModel) {
    return ListView.builder(
      itemCount: viewModel.guards.length,
      itemBuilder: (context, index) {
        final guard = viewModel.guards[index];
        return Card(
          margin: EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.blue[100],
              child: Icon(Icons.person, color: Colors.blue[600]),
            ),
            title: Text(
              guard.name,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('ID: ${guard.guardId}'),
            trailing: Icon(Icons.arrow_forward_ios),
            onTap: () => _selectGuard(context, viewModel, guard),
          ),
        );
      },
    );
  }

  void _selectGuard(
      BuildContext context, GuardViewModel viewModel, Guard guard) {
    viewModel.selectGuard(guard);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CameraScreen(),
      ),
    );
  }

  void _navigateToRegistration(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RegistrationScreen(),
      ),
    );
  }

  void _showWelcomeScreen(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => WelcomeScreen(),
      ),
    );
  }
}
