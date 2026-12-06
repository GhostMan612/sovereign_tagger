import 'package:flutter/material.dart';

import '../core/ghost_memory.dart';

class GhostMemoryResetButton extends StatelessWidget {
  const GhostMemoryResetButton({super.key});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      key: const ValueKey('memory_reset_open'),
      onPressed: () async {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: Colors.black,
            shape: const RoundedRectangleBorder(side: BorderSide(color: Colors.redAccent)),
            title: const Text("FORGET WHAT YOU'VE LEARNED?", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.redAccent)),
            content: const Text("Erases Ghost's play history, artist counts and name fixes from this phone. Nothing is recoverable.", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white70, fontSize: 12)),
            actions: [
              TextButton(key: const ValueKey('memory_reset_keep'), onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text("KEEP IT", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.white70))),
              TextButton(key: const ValueKey('memory_reset_forget'), onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text("FORGET IT", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.redAccent))),
            ],
          ),
        );
        if (confirm != true || !context.mounted) return;
        await GhostMemory.forgetAll();
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('> GHOST MEMORY ERASED. PLAY HISTORY, ARTIST COUNTS AND NAME FIXES GONE.', style: TextStyle(fontFamily: 'ShareTechMono')),
          backgroundColor: Colors.black,
        ));
      },
      icon: const Icon(Icons.psychology_alt, color: Colors.redAccent),
      label: const Text("FORGET WHAT YOU'VE LEARNED", style: TextStyle(fontFamily: 'ShareTechMono', color: Colors.redAccent, fontWeight: FontWeight.bold)),
      style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.redAccent), backgroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 16)),
    );
  }
}
