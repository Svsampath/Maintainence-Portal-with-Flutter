import 'package:flutter/material.dart';
import 'package:login_app/http_client.dart';

class WorkOrderPage extends StatefulWidget {
  final String userId;

  const WorkOrderPage({super.key, required this.userId});

  @override
  State<WorkOrderPage> createState() => _WorkOrderPageState();
}

class _WorkOrderPageState extends State<WorkOrderPage> {
  List<dynamic> workOrders = [];
  bool isLoading = true;
  String errorMessage = '';
  // Added for search functionality
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchWorkOrders();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> fetchWorkOrders() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });
    try {
      final response = await HttpClient().dio.get('/wos', queryParameters: {
        'pernr': widget.userId,
      });

      if (response.statusCode == 200) {
        final data = response.data;
        setState(() {
          // Backend returns {success: true, workorders: [...]}
          if (data['success'] == true && data['workorders'] != null) {
            workOrders = List<dynamic>.from(data['workorders']);
          } else {
            workOrders = [];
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
        errorMessage = 'Failed to fetch work orders: $e';
        isLoading = false;
      });
    }
  }

  String _getFieldDisplayName(String fieldName) {
    final fieldMapping = {
      'pernr': 'Personnel Number',
      'aufnr': 'Order Number',
      'auart': 'Order Type',
      'auftyp': 'Order Category',
      'ernam': 'Created By',
      'refnr': 'Reference Number',
      'erdat': 'Creation Date',
      'aenam': 'Changed By',
      'aedat': 'Changed Date',
      'ktext': 'Description',
      'bukrs': 'Company Code',
      'werks': 'Plant',
      'kokrs': 'Controlling Area',
      'phas0': 'Phase 0',
      'phas1': 'Phase 1',
      'phas2': 'Phase 2',
      'phas3': 'Phase 3',
      'kostl': 'Cost Center',
      'objnr': 'Object Number',
      'vaplz': 'Work Center',
      'aezeit': 'Change Time',
      'erfzeit': 'Entry Time',
      'arbid': 'Work ID',
      'rmzhl': 'Operation Counter',
      'rueck': 'Confirmation',
      'ismnw': 'Actual Start',
      'ismne': 'Actual Finish',
      'isdd': 'Scheduled Start Date',
      'iedd': 'Scheduled End Date',
      'iedz': 'Scheduled End Time',
      'isdz': 'Scheduled Start Time',
      'aufpl': 'Routing',
      'ltxa1': 'Long Text',
    };
    return fieldMapping[fieldName] ?? fieldName;
  }

  @override
  Widget build(BuildContext context) {
    // Filter work orders based on the search query
    final filteredWorkOrders = workOrders.where((workOrder) {
      final orderNumber = (workOrder['aufnr']?.toString() ?? '').toLowerCase();
      final description = (workOrder['ktext']?.toString() ?? '').toLowerCase();
      final query = _searchQuery.toLowerCase();
      return orderNumber.contains(query) || description.contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Work Orders'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56.0),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search work orders...',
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
                        onPressed: fetchWorkOrders,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : filteredWorkOrders.isEmpty && _searchQuery.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.work_off,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No work orders found',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  : filteredWorkOrders.isEmpty && _searchQuery.isNotEmpty
                      ? const Center(
                          child: Text(
                            'No matching work orders',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: fetchWorkOrders,
                          child: ListView.builder(
                            itemCount: filteredWorkOrders.length,
                            itemBuilder: (context, index) {
                              final workOrder = filteredWorkOrders[index];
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
                                      Icons.work,
                                      color: Colors.orange,
                                    ),
                                  ),
                                  title: Text(
                                    workOrder['ktext'] ?? 'No Description',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (workOrder['aufnr'] != null)
                                        Text('Order Number: ${workOrder['aufnr']}'),
                                      if (workOrder['erdat'] != null)
                                        Text('Created Date: ${workOrder['erdat']}'),
                                      if (workOrder['auart'] != null)
                                        Text('Order Type: ${workOrder['auart']}'),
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
                                        title: Text(workOrder['aufnr'] ?? 'Work Order Details'),
                                        content: SingleChildScrollView(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: workOrder.entries.map<Widget>((entry) {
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