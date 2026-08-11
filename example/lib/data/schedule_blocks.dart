class Block {
  const Block({
    required this.time,
    required this.label,
    required this.minutes,
    this.active = false,
  });

  final String time;
  final String label;
  final int minutes;
  final bool active;
}

const List<Block> today = <Block>[
  Block(time: '09:00', label: 'Inbox zero', minutes: 25),
  Block(time: '09:40', label: 'Deep work', minutes: 50, active: true),
  Block(time: '11:00', label: 'Design review', minutes: 30),
  Block(time: '14:00', label: 'Write RFC', minutes: 50),
  Block(time: '16:30', label: 'Walk', minutes: 20),
];
