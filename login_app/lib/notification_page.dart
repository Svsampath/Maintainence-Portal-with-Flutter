import 'package:flutter/material.dart';
import 'package:login_app/http_client.dart';

class NotificationPage extends StatefulWidget {
  final String userId;

  const NotificationPage({super.key, required this.userId});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  List<dynamic> notifications = [];
  bool isLoading = true;
  String errorMessage = '';
  // Added for search functionality
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchNotifications();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> fetchNotifications() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });
    try {
      final response = await HttpClient().dio.get('/noti', queryParameters: {
        'pernr': widget.userId,
      });

      if (response.statusCode == 200) {
        final data = response.data;
        setState(() {
          // Backend returns {success: true, notifications: [...]}
          if (data['success'] == true && data['notifications'] != null) {
            notifications = List<dynamic>.from(data['notifications']);
          } else {
            notifications = [];
          }
          isLoading = false;
        });
      } else {
        setState(() {
          errorMessage = 'Error: ${response.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to fetch notifications: $e';
        isLoading = false;
      });
    }
  }

  String _getFieldDisplayName(String fieldName) {
    final fieldMapping = {
      'pernr': 'Personnel Number',
      'qmnum': 'Notification Number',
      'qmart': 'Notification Type',
      'qmtxt': 'Description',
      'artpr': 'Problem Type',
      'priok': 'Priority',
      'ernam': 'Created By',
      'aedat': 'Date',
      'mzeit': 'Time',
      'strur': 'Deadline',
      'aufnr': 'Order Number',
      'objnr': 'Object Number',
      'qmdab': 'Start Date',
      'qmzab': 'End Date',
      'bezdt': 'Reference Date',
      'arbplwerk': 'Work Center',
    };
    return fieldMapping[fieldName] ?? fieldName;
  }

  @override
  Widget build(BuildContext context) {
    // Filter notifications based on the search query
    final filteredNotifications = notifications.where((notification) {
      final description = (notification['qmtxt']?.toString() ?? '').toLowerCase();
      final number = (notification['qmnum']?.toString() ?? '').toLowerCase();
      final query = _searchQuery.toLowerCase();
      return description.contains(query) || number.contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56.0),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search notifications...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage.isNotEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        errorMessage,
                        style: const TextStyle(fontSize: 16),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: fetchNotifications,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : filteredNotifications.isEmpty && _searchQuery.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.notifications_off,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No notifications found',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  : filteredNotifications.isEmpty && _searchQuery.isNotEmpty
                      ? const Center(
                          child: Text(
                            'No matching notifications',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: fetchNotifications,
                          child: ListView.builder(
                            itemCount: filteredNotifications.length,
                            itemBuilder: (context, index) {
                              final notification = filteredNotifications[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                child: ListTile(
                                  leading: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: Colors.orange.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Icon(
                                      Icons.notifications,
                                      color: Colors.orange,
                                    ),
                                  ),
                                  title: Text(
                                    notification['qmtxt'] ?? 'No Description',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (notification['aedat'] != null)
                                        Text('Date: ${notification['aedat']}'),
                                      if (notification['qmnum'] != null)
                                        Text('Number: ${notification['qmnum']}'),
                                      if (notification['priok'] != null)
                                        Text('Priority: ${notification['priok']}'),
                                    ],
                                  ),
                                  trailing: Icon(
                                    Icons.arrow_forward_ios,
                                    color: Colors.grey[400],
                                    size: 16,
                                  ),
                                  onTap: () {
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: Text(notification['qmnum'] ?? 'Notification Details'),
                                        content: SingleChildScrollView(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: notification.entries.map<Widget>((entry) {
                                              String key = entry.key.toString();
                                              String value = entry.value?.toString() ?? 'N/A';
                                              String displayName = _getFieldDisplayName(key);
                                              return Padding(
                                                padding: const EdgeInsets.symmetric(vertical: 4),
                                                child: Row(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    SizedBox(
                                                      width: 120,
                                                      child: Text(
                                                        '$displayName:',
                                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                                      ),
                                                    ),
                                                    Expanded(child: Text(value)),
                                                  ],
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.of(context).pop(),
                                            child: const Text('Close'),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
    );
  }
}