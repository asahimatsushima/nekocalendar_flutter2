import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(NekoMaruCalendar());
}

class NekoMaruCalendar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ねこまるカレンダー',
      theme: ThemeData(
        primaryColor: Color(0xFFeaf4ff),
        scaffoldBackgroundColor: Color(0xFFeaf4ff),
        fontFamily: 'KTEGAKI',
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Color(0xFF007bff)),
        ),
      ),
      home: CalendarHomePage(),
    );
  }
}

class CalendarHomePage extends StatefulWidget {
  @override
  _CalendarHomePageState createState() => _CalendarHomePageState();
}

class _CalendarHomePageState extends State<CalendarHomePage> {
  late Map<DateTime, List<Map<String, dynamic>>> _events;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  final _eventController = TextEditingController();
  String _selectedColor = '青';

  final Map<String, String> colorMap = {
    '赤': '#ff4d4d',
    '青': '#4da6ff',
    '黄色': '#ffff66',
    '緑': '#66ff66',
    'ピンク': '#ff99cc',
    '紫': '#cc99ff',
  };

  @override
  void initState() {
    super.initState();
    _events = {};
    _fetchEvents();
  }

  void _fetchEvents() async {
    final snapshot =
        await FirebaseFirestore.instance.collection('events').get();
    Map<DateTime, List<Map<String, dynamic>>> loadedEvents = {};

    for (var doc in snapshot.docs) {
      final data = doc.data();
      final date = DateTime.parse(data['date']);
      final title = data['title'] ?? '';
      final color = data['color'] ?? '#4da6ff';

      final normalizedDate = DateTime.utc(date.year, date.month, date.day);
      if (loadedEvents[normalizedDate] == null) {
        loadedEvents[normalizedDate] = [];
      }
      loadedEvents[normalizedDate]!.add({'title': title, 'color': color});
    }

    setState(() {
      _events = loadedEvents;
    });
  }

  List<Map<String, dynamic>> _getEventsForDay(DateTime day) {
    return _events[DateTime.utc(day.year, day.month, day.day)] ?? [];
  }

  Future<void> _addEvent(String title, DateTime date, String colorName) async {
    final hexColor = colorMap[colorName] ?? '#4da6ff';
    await FirebaseFirestore.instance.collection('events').add({
      'title': title,
      'date': DateFormat('yyyy-MM-dd').format(date),
      'color': hexColor,
    });

    final eventDate = DateTime.utc(date.year, date.month, date.day);
    setState(() {
      _events[eventDate] = (_events[eventDate] ?? []) +
          [
            {'title': title, 'color': hexColor}
          ];
    });
  }

  void _showAddEventDialog() {
    _eventController.clear();
    _selectedColor = '青';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFFeaf4ff),
        title: Text("予定を追加", style: TextStyle(color: Color(0xFF007bff))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _eventController,
              decoration: InputDecoration(labelText: '予定内容'),
            ),
            DropdownButton<String>(
              value: _selectedColor,
              items: colorMap.keys.map((String colorName) {
                return DropdownMenuItem<String>(
                  value: colorName,
                  child: Text(colorName),
                );
              }).toList(),
              onChanged: (String? newColor) {
                setState(() {
                  _selectedColor = newColor!;
                });
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: Text("キャンセル", style: TextStyle(fontSize: 12)),
          ),
          TextButton(
            onPressed: () {
              if (_eventController.text.isNotEmpty && _selectedDay != null) {
                _addEvent(_eventController.text, _selectedDay!, _selectedColor);
                Navigator.pop(context);
              }
            },
            child: Text("追加", style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('ねこまるカレンダー', style: TextStyle(color: Color(0xFF007bff))),
        backgroundColor: Color(0xFFeaf4ff),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.add, color: Color(0xFF007bff)),
            onPressed: _showAddEventDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          TableCalendar(
            locale: 'ja_JP',
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selected, focused) {
              setState(() {
                _selectedDay = selected;
                _focusedDay = focused;
              });
            },
            eventLoader: _getEventsForDay,
            calendarStyle: CalendarStyle(
              todayDecoration: BoxDecoration(
                color: Color(0xFFa3d4ff),
                shape: BoxShape.circle,
              ),
              selectedDecoration: BoxDecoration(
                color: Color(0xFF007bff),
                shape: BoxShape.circle,
              ),
              markerDecoration: BoxDecoration(
                color: Colors.pinkAccent,
                shape: BoxShape.circle,
              ),
              markersAlignment: Alignment.bottomCenter,
            ),
            headerStyle: HeaderStyle(
              titleCentered: true,
              formatButtonVisible: false,
              titleTextStyle: TextStyle(
                fontSize: 20,
                color: Color(0xFF007bff),
              ),
              leftChevronIcon:
                  Icon(Icons.chevron_left, color: Color(0xFF007bff)),
              rightChevronIcon:
                  Icon(Icons.chevron_right, color: Color(0xFF007bff)),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              children:
                  _getEventsForDay(_selectedDay ?? _focusedDay).map((event) {
                return ListTile(
                  title: Text(
                    event['title'],
                    style: TextStyle(
                      color: Color(0xFF007bff),
                      fontSize: 14,
                    ),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: Color(
                        int.parse(event['color'].substring(1, 7), radix: 16) +
                            0xFF000000),
                    radius: 6,
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
