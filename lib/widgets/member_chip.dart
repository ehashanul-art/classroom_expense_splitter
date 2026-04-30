import 'package:flutter/material.dart';
import '../models/member.dart';

class MemberChip extends StatelessWidget {
  final MemberModel member;
  const MemberChip({super.key, required this.member});

  @override
  Widget build(BuildContext context) {
    final initials = member.name.isNotEmpty
        ? member.name.trim().split(' ').map((s) => s.isEmpty ? '' : s[0]).take(2).join()
        : member.email.substring(0, 2).toUpperCase();

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // 1. Modern Avatar Container
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Center(
            child: Text(
              initials,
              style: TextStyle(
                color: Theme.of(context).primaryColor, // Electric Blue text
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // 2. Name Label
        SizedBox(
          width: 70,
          child: Text(
            member.name,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
            maxLines: 1,
          ),
        )
      ],
    );
  }
}