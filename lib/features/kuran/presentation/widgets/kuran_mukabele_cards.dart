import 'package:flutter/material.dart';

String _formatMukabeleLastRead(DateTime? lastReadDate) {
  if (lastReadDate == null) return 'Son dinleme: Bugün';
  final now = DateTime.now();
  final isToday = lastReadDate.year == now.year &&
      lastReadDate.month == now.month &&
      lastReadDate.day == now.day;
  if (isToday) return 'Son dinleme: Bugün';
  return 'Son: ${lastReadDate.day}.${lastReadDate.month.toString().padLeft(2, '0')}';
}

class ActiveMukabeleCard extends StatelessWidget {
  final String title;
  final int currentPage;
  final int progressPercent;
  final int todayPages;
  final DateTime? lastReadDate;
  final VoidCallback onDetailTap;
  final VoidCallback onContinueTap;

  const ActiveMukabeleCard({
    super.key,
    required this.title,
    required this.currentPage,
    required this.progressPercent,
    required this.todayPages,
    required this.lastReadDate,
    required this.onDetailTap,
    required this.onContinueTap,
  });

  @override
  Widget build(BuildContext context) {
    final lastReadText = _formatMukabeleLastRead(lastReadDate);
    final juzNo = (currentPage / 20).ceil().clamp(1, 30);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onDetailTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 165,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0E4334), Color(0xFF082B21)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFD4AF37), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0E4334).withValues(alpha: 0.4),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Text('🕌', style: TextStyle(fontSize: 14)),
                  SizedBox(width: 5),
                  Text(
                    'Mukabele',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFFD54F),
                    ),
                  ),
                ],
              ),
              _MukabeleCardBody(
                title: title,
                juzNo: juzNo,
                currentPage: currentPage,
                todayPages: todayPages,
                lastReadText: lastReadText,
              ),
              _MukabeleProgressBar(progressPercent: progressPercent),
              _MukabeleContinueButton(onTap: onContinueTap),
            ],
          ),
        ),
      ),
    );
  }
}

class _MukabeleCardBody extends StatelessWidget {
  final String title;
  final int juzNo;
  final int currentPage;
  final int todayPages;
  final String lastReadText;

  const _MukabeleCardBody({
    required this.title,
    required this.juzNo,
    required this.currentPage,
    required this.todayPages,
    required this.lastReadText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$juzNo. Cüz • $currentPage. Sayfa',
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Color(0xFFE0EBE7),
          ),
        ),
        const SizedBox(height: 1),
        Text(
          'Bugün: $todayPages sayfa',
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
            color: Color(0xFFFFD54F),
          ),
        ),
        const SizedBox(height: 1),
        Text(
          lastReadText,
          style: const TextStyle(fontSize: 8.5, color: Color(0xFFB2DFDB)),
        ),
      ],
    );
  }
}

class _MukabeleProgressBar extends StatelessWidget {
  final int progressPercent;

  const _MukabeleProgressBar({required this.progressPercent});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: (progressPercent / 100.0).clamp(0.01, 1.0),
              minHeight: 4,
              backgroundColor: Colors.white24,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFFD4AF37)),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '%$progressPercent',
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
            color: Color(0xFFFFE082),
          ),
        ),
      ],
    );
  }
}

class _MukabeleContinueButton extends StatelessWidget {
  final VoidCallback onTap;

  const _MukabeleContinueButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFD4AF37),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 5),
          alignment: Alignment.center,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Mukabeleye Devam',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF14241E),
                ),
              ),
              SizedBox(width: 3),
              Icon(
                Icons.play_arrow_rounded,
                size: 13,
                color: Color(0xFF14241E),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyMukabeleCard extends StatelessWidget {
  final VoidCallback onStartTap;

  const EmptyMukabeleCard({super.key, required this.onStartTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onStartTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 165,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0E4334), Color(0xFF082B21)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFFD4AF37).withValues(alpha: 0.8),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0E4334).withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Text('🕌', style: TextStyle(fontSize: 15)),
                  SizedBox(width: 6),
                  Text(
                    'Mukabele Hatmi',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFFD54F),
                    ),
                  ),
                ],
              ),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mukabele Başlat',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Kelime takipli dinleme',
                    style: TextStyle(fontSize: 9.5, color: Color(0xFFE0EBE7)),
                  ),
                ],
              ),
              _EmptyMukabeleStartButton(onTap: onStartTap),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyMukabeleStartButton extends StatelessWidget {
  final VoidCallback onTap;

  const _EmptyMukabeleStartButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFD4AF37),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Mukabele Başlat',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF14241E),
                ),
              ),
              SizedBox(width: 3),
              Icon(
                Icons.arrow_forward_rounded,
                size: 11,
                color: Color(0xFF14241E),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
