import 'package:flutter/material.dart';
import '../../../../core/constants/surah_data_provider.dart';

class DynamicSurahCard extends StatelessWidget {
  final DynamicSurahInfo info;
  final VoidCallback onDetailTap;
  final VoidCallback onReadTap;
  final VoidCallback onAllSurahsTap;

  const DynamicSurahCard({
    super.key,
    required this.info,
    required this.onDetailTap,
    required this.onReadTap,
    required this.onAllSurahsTap,
  });

  @override
  Widget build(BuildContext context) {
    const coralBg = Color(0xFFEF7C65);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onDetailTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 160,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: coralBg,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: coralBg.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(info.icon, style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      info.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFFDE1DB),
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
              _DynamicSurahCenterInfo(info: info),
              _DynamicSurahActionsRow(
                coralBg: coralBg,
                onReadTap: onReadTap,
                onAllSurahsTap: onAllSurahsTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DynamicSurahCenterInfo extends StatelessWidget {
  final DynamicSurahInfo info;

  const _DynamicSurahCenterInfo({required this.info});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          info.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          info.sizeInfo,
          style: const TextStyle(fontSize: 9.5, color: Color(0xFFFAD0C6)),
        ),
        const SizedBox(height: 2),
        Text(
          info.virtue,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 8,
            color: Color(0xFFFFE3DC),
            height: 1.15,
          ),
        ),
      ],
    );
  }
}

class _DynamicSurahActionsRow extends StatelessWidget {
  final Color coralBg;
  final VoidCallback onReadTap;
  final VoidCallback onAllSurahsTap;

  const _DynamicSurahActionsRow({
    required this.coralBg,
    required this.onReadTap,
    required this.onAllSurahsTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onReadTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              child: Text(
                'Oku ↗',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  color: coralBg,
                ),
              ),
            ),
          ),
        ),
        InkWell(
          onTap: onAllSurahsTap,
          child: const Text(
            'Tümü ➔',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: Color(0xFFFDE1DB),
            ),
          ),
        ),
      ],
    );
  }
}
