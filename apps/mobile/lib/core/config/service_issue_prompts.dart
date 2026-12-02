/// Service-specific issue input hints and quick-tap suggestion chips
/// used on the job booking details screen.
class ServiceIssuePrompt {
  final String hint;
  final List<String> suggestions;

  const ServiceIssuePrompt({
    required this.hint,
    required this.suggestions,
  });
}

ServiceIssuePrompt getIssuePromptForSkill(String skill) {
  final s = skill.toLowerCase();
  if (s.contains('plumb') || s.contains('water') || s.contains('geyser')) {
    return const ServiceIssuePrompt(
      hint: 'e.g. Kitchen sink tap leaking continuously...',
      suggestions: [
        'Tap leaking',
        'Low water flow',
        'Sink pipe blocked',
        'Flush tank issue',
        'Geyser leak',
      ],
    );
  }
  if (s.contains('electric') || s.contains('mcb') || s.contains('fan')) {
    return const ServiceIssuePrompt(
      hint: 'e.g. Switchboard sparking in kitchen...',
      suggestions: [
        'MCB tripping',
        'Fan humming/slow',
        'Switchboard sparking',
        'Socket not working',
        'Power fluctuation',
      ],
    );
  }
  if (s.contains('ac') || s.contains('cool')) {
    return const ServiceIssuePrompt(
      hint: 'e.g. Split AC blowing warm air and dripping water...',
      suggestions: [
        'AC not cooling',
        'Water dripping',
        'Foam-jet service',
        'Unusual noise',
        'Gas refill check',
      ],
    );
  }
  if (s.contains('laptop')) {
    return const ServiceIssuePrompt(
      hint: 'e.g. Laptop overheating and shutting down...',
      suggestions: [
        'Overheating / fan loud',
        'Slow performance',
        'Keyboard / hinge issue',
        'No display',
        'Battery not charging',
      ],
    );
  }
  if (s.contains('phone') || s.contains('mobile')) {
    return const ServiceIssuePrompt(
      hint: 'e.g. Cracked display and touch not responding...',
      suggestions: [
        'Screen flickering',
        'Battery drains fast',
        "Won't turn on",
        'Charging port loose',
        'Speaker muffled',
      ],
    );
  }
  if (s.contains('carpenter') || s.contains('door') || s.contains('lock')) {
    return const ServiceIssuePrompt(
      hint: 'e.g. Main door lock jammed or wardrobe hinge loose...',
      suggestions: [
        'Door lock jammed',
        'Wardrobe hinge loose',
        'Drawer channel stuck',
        'Door alignment',
        'Furniture repair',
      ],
    );
  }
  if (s.contains('stove') || s.contains('gas') || s.contains('hob')) {
    return const ServiceIssuePrompt(
      hint: 'e.g. Gas burner flame very low or auto-ignition clicking...',
      suggestions: [
        'Low burner flame',
        'Auto-ignition fault',
        'Gas smell / leak check',
        'Knob jammed',
        'Hob servicing',
      ],
    );
  }
  return const ServiceIssuePrompt(
    hint: 'e.g. Describe what needs fixing and which room...',
    suggestions: [
      'Not working properly',
      'Making unusual noise',
      'Needs inspection',
      'Urgent repair',
    ],
  );
}
