import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../yeroo_design_system.dart';

/// Shared data model for promotional banners rendered by [YerooPromoCarousel].
class YerooBannerItem {
  final String id;
  final String title;
  final String highlightTitle;
  final String subtitle;
  final String ctaText;
  final String imageUrl;
  final String targetType;
  final String? targetId;

  const YerooBannerItem({
    required this.id,
    required this.title,
    required this.highlightTitle,
    required this.subtitle,
    required this.ctaText,
    required this.imageUrl,
    required this.targetType,
    this.targetId,
  });
}

/// Custom vector mark matching the official Yeroo Solutions stylized "Y".
class YerooLogoMark extends StatelessWidget {
  final double size;
  final Color color;

  const YerooLogoMark({
    super.key,
    this.size = 34,
    this.color = YerooColors.vividYellow,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _YerooLogoPainter(color: color),
      ),
    );
  }
}

class _YerooLogoPainter extends CustomPainter {
  final Color color;
  _YerooLogoPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final path = Path()
      ..moveTo(w * 0.06, h * 0.14)
      ..cubicTo(w * 0.04, h * 0.05, w * 0.24, h * 0.04, w * 0.32, h * 0.15)
      ..quadraticBezierTo(w * 0.43, h * 0.30, w * 0.50, h * 0.42)
      ..cubicTo(w * 0.60, h * 0.24, w * 0.76, h * 0.07, w * 0.94, h * 0.08)
      ..cubicTo(w * 0.99, h * 0.09, w * 0.97, h * 0.23, w * 0.88, h * 0.32)
      ..cubicTo(w * 0.73, h * 0.47, w * 0.58, h * 0.65, w * 0.48, h * 0.88)
      ..cubicTo(w * 0.44, h * 0.96, w * 0.29, h * 0.96, w * 0.25, h * 0.90)
      ..cubicTo(w * 0.22, h * 0.85, w * 0.30, h * 0.72, w * 0.35, h * 0.61)
      ..cubicTo(w * 0.23, h * 0.44, w * 0.09, h * 0.27, w * 0.06, h * 0.14)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _YerooLogoPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Official Yeroo Solutions header lockup (logo + stacked title).
class YerooBrandBadge extends StatelessWidget {
  final double logoSize;

  const YerooBrandBadge({super.key, this.logoSize = 32});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        YerooLogoMark(size: logoSize),
        const SizedBox(width: YerooSpacing.sm),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Yeroo', style: YerooTypography.brandPrimary),
            Text('Solutions', style: YerooTypography.brandAccent),
          ],
        ),
      ],
    );
  }
}

/// Static vivid-yellow location indicator (no pulsing or blinking animation).
class YerooLocationIndicator extends StatelessWidget {
  final bool showDetails;
  final String areaName;
  final String statusText;
  final VoidCallback? onTap;

  const YerooLocationIndicator({
    super.key,
    this.showDetails = true,
    this.areaName = 'Nekemte',
    this.statusText = 'Tracking your location...',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pinColumn = const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.location_on_rounded,
          color: YerooColors.vividYellow,
          size: 20,
        ),
        Icon(
          Icons.near_me_rounded,
          color: YerooColors.vividYellow,
          size: 9,
        ),
      ],
    );

    if (!showDetails) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(YerooRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: pinColumn,
        ),
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(YerooRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            pinColumn,
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          areaName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: YerooTypography.brandPrimary.copyWith(
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: YerooColors.white,
                        size: 18,
                      ),
                    ],
                  ),
                  Text(
                    statusText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: YerooTypography.caption.copyWith(
                      color: YerooColors.mutedOnDark,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared dark header for Home, Restaurant Menu, and Shopping pages.
/// Never contains a cart icon.
class YerooAppHeader extends StatelessWidget {
  final bool showBackButton;
  final VoidCallback? onBackTap;
  final bool showLocationDetails;
  final String areaName;
  final String locationStatusText;
  final VoidCallback? onLocationTap;
  final VoidCallback onProfileTap;

  const YerooAppHeader({
    super.key,
    this.showBackButton = false,
    this.onBackTap,
    this.showLocationDetails = true,
    this.areaName = 'Nekemte',
    this.locationStatusText = 'Tracking your location...',
    this.onLocationTap,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: YerooColors.richBlack,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            showBackButton ? 8 : 16,
            10,
            16,
            12,
          ),
          child: Row(
            children: [
              if (showBackButton) ...[
                IconButton(
                  onPressed: onBackTap ?? () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    color: YerooColors.vividYellow,
                    size: 32,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              const YerooBrandBadge(logoSize: 30),
              if (showLocationDetails) ...[
                Container(
                  width: 1,
                  height: 30,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: YerooColors.white.withValues(alpha: 0.22),
                ),
                Expanded(
                  child: YerooLocationIndicator(
                    showDetails: true,
                    areaName: areaName,
                    statusText: locationStatusText,
                    onTap: onLocationTap,
                  ),
                ),
              ] else ...[
                const Spacer(),
                Container(
                  width: 1,
                  height: 30,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: YerooColors.white.withValues(alpha: 0.22),
                ),
                YerooLocationIndicator(
                  showDetails: false,
                  areaName: areaName,
                  statusText: locationStatusText,
                  onTap: onLocationTap,
                ),
              ],
              const SizedBox(width: 10),
              GestureDetector(
                onTap: onProfileTap,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: YerooColors.richBlack,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: YerooColors.vividYellow,
                      width: 1.8,
                    ),
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    color: YerooColors.white,
                    size: 21,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Anchored top-right white profile dropdown card with upward caret pointer.
class YerooProfileDropdown extends StatelessWidget {
  final String fullName;
  final String phone;
  final VoidCallback onProfileInfoTap;
  final VoidCallback onLogoutTap;

  const YerooProfileDropdown({
    super.key,
    required this.fullName,
    required this.phone,
    required this.onProfileInfoTap,
    required this.onLogoutTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: CustomPaint(
            size: const Size(16, 8),
            painter: _UpCaretPainter(),
          ),
        ),
        Container(
          width: 224,
          decoration: BoxDecoration(
            color: YerooColors.white,
            borderRadius: BorderRadius.circular(YerooRadius.lg),
            boxShadow: YerooShadows.dropdown,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: YerooColors.richBlack.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: YerooColors.richBlack,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: YerooTypography.cardTitle.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            phone.isNotEmpty ? phone : 'Yeroo Customer',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: YerooTypography.caption.copyWith(
                              color: YerooColors.mutedOnLight,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: YerooColors.lightBorder),
              InkWell(
                onTap: onProfileInfoTap,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        color: YerooColors.richBlack,
                        size: 19,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Profile Information',
                        style: YerooTypography.cardTitle.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(height: 1, color: YerooColors.lightBorder),
              InkWell(
                onTap: onLogoutTap,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(YerooRadius.lg),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.logout_rounded,
                        color: YerooColors.richBlack,
                        size: 19,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Logout',
                        style: YerooTypography.cardTitle.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UpCaretPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = YerooColors.white
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Auto-sliding horizontal promotional banner carousel with pagination indicators.
class YerooPromoCarousel extends StatefulWidget {
  final List<YerooBannerItem> banners;
  final ValueChanged<YerooBannerItem> onBannerTap;
  final double viewportFraction;
  final double height;
  final EdgeInsetsGeometry cardMargin;

  const YerooPromoCarousel({
    super.key,
    required this.banners,
    required this.onBannerTap,
    this.viewportFraction = 0.89,
    this.height = 170,
    this.cardMargin = const EdgeInsets.symmetric(horizontal: 6),
  });

  @override
  State<YerooPromoCarousel> createState() => _YerooPromoCarouselState();
}

class _YerooPromoCarouselState extends State<YerooPromoCarousel> {
  static const int _virtualPageBase = 1000;

  PageController? _controller;
  Timer? _autoTimer;
  int _activeIndex = 0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  @override
  void didUpdateWidget(covariant YerooPromoCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banners.length != widget.banners.length ||
        oldWidget.viewportFraction != widget.viewportFraction) {
      _initController();
    }
  }

  void _initController() {
    _autoTimer?.cancel();
    _controller?.dispose();
    _activeIndex = 0;
    final count = widget.banners.length;
    if (count == 0) {
      _controller = null;
      return;
    }

    final initialPage = count > 1 ? count * _virtualPageBase : 0;
    _controller = PageController(
      viewportFraction: count > 1 ? widget.viewportFraction : 0.92,
      initialPage: initialPage,
    );

    if (count > 1) {
      _autoTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (!mounted ||
            _isDragging ||
            _controller == null ||
            !_controller!.hasClients) {
          return;
        }
        final current =
            _controller!.page?.round() ?? (count * _virtualPageBase);
        _controller!.animateToPage(
          current + 1,
          duration: const Duration(milliseconds: 480),
          curve: Curves.easeInOut,
        );
      });
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banners = widget.banners;
    if (banners.isEmpty || _controller == null) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        SizedBox(
          height: widget.height,
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification is ScrollStartNotification) {
                if (notification.dragDetails != null) _isDragging = true;
              } else if (notification is ScrollEndNotification) {
                _isDragging = false;
              }
              return false;
            },
            child: PageView.builder(
              controller: _controller,
              itemCount:
                  banners.length > 1 ? banners.length * 2000 : banners.length,
              onPageChanged: (index) {
                setState(() => _activeIndex = index % banners.length);
              },
              itemBuilder: (_, index) {
                final banner = banners[index % banners.length];
                return _YerooBannerCard(
                  banner: banner,
                  margin: widget.cardMargin,
                  onCtaTap: () => widget.onBannerTap(banner),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(banners.length, (idx) {
            final isActive = idx == _activeIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: isActive ? 9 : 8,
              height: isActive ? 9 : 8,
              decoration: BoxDecoration(
                color: isActive
                    ? YerooColors.vividYellow
                    : YerooColors.richBlack.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _YerooBannerCard extends StatelessWidget {
  final YerooBannerItem banner;
  final EdgeInsetsGeometry margin;
  final VoidCallback onCtaTap;

  const _YerooBannerCard({
    required this.banner,
    required this.margin,
    required this.onCtaTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: YerooColors.richBlack,
        borderRadius: BorderRadius.circular(YerooRadius.xl),
        boxShadow: YerooShadows.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            left: 96,
            child: Image.network(
              banner.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: YerooColors.darkSurface,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 24),
                child: Icon(
                  Icons.local_offer_rounded,
                  size: 62,
                  color: YerooColors.vividYellow.withValues(alpha: 0.45),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  stops: const [0.0, 0.44, 0.72, 1.0],
                  colors: [
                    YerooColors.richBlack,
                    YerooColors.richBlack.withValues(alpha: 0.96),
                    YerooColors.richBlack.withValues(alpha: 0.40),
                    YerooColors.richBlack.withValues(alpha: 0.06),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(painter: _BannerAccentPainter()),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: 0.64,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    banner.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: YerooTypography.greetingBase.copyWith(
                      fontSize: 20,
                      height: 1.12,
                    ),
                  ),
                  if (banner.highlightTitle.isNotEmpty)
                    Text(
                      banner.highlightTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YerooTypography.greetingHighlight.copyWith(
                        fontSize: 20,
                        height: 1.12,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    banner.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: YerooTypography.greetingSubtitle.copyWith(
                      fontSize: 12,
                      height: 1.25,
                    ),
                  ),
                  const Spacer(),
                  YerooPrimaryButton(
                    label: banner.ctaText,
                    showArrow: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    fontSize: 12.5,
                    onPressed: onCtaTap,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerAccentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = YerooColors.vividYellow
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final topArc = Path()
      ..moveTo(w * 0.56, 0)
      ..lineTo(w * 0.65, 0)
      ..quadraticBezierTo(w * 0.59, h * 0.22, w * 0.51, h * 0.30)
      ..quadraticBezierTo(w * 0.55, h * 0.16, w * 0.56, 0)
      ..close();

    final bottomArc = Path()
      ..moveTo(w * 0.44, h)
      ..quadraticBezierTo(w * 0.64, h * 0.86, w * 0.90, h)
      ..close();

    canvas.drawPath(topArc, paint);
    canvas.drawPath(bottomArc, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Crisp 3D isometric box cube matching the Package category icon in the mockup.
class YerooPackageIcon extends StatelessWidget {
  final double size;
  final Color fillColor;
  final Color seamColor;

  const YerooPackageIcon({
    super.key,
    this.size = 26,
    this.fillColor = YerooColors.richBlack,
    this.seamColor = YerooColors.white,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PackageCubePainter(
          fillColor: fillColor,
          seamColor: seamColor,
        ),
      ),
    );
  }
}

class _PackageCubePainter extends CustomPainter {
  final Color fillColor;
  final Color seamColor;

  _PackageCubePainter({required this.fillColor, required this.seamColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final top = Offset(cx, h * 0.08);
    final topRight = Offset(w * 0.90, h * 0.28);
    final botRight = Offset(w * 0.90, h * 0.72);
    final bottom = Offset(cx, h * 0.92);
    final botLeft = Offset(w * 0.10, h * 0.72);
    final topLeft = Offset(w * 0.10, h * 0.28);
    final center = Offset(cx, h * 0.48);

    final hexPath = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(topRight.dx, topRight.dy)
      ..lineTo(botRight.dx, botRight.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(botLeft.dx, botLeft.dy)
      ..lineTo(topLeft.dx, topLeft.dy)
      ..close();

    canvas.drawPath(
      hexPath,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    final seamPaint = Paint()
      ..color = seamColor
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    final seamPath = Path()
      ..moveTo(topLeft.dx, topLeft.dy)
      ..lineTo(center.dx, center.dy)
      ..lineTo(topRight.dx, topRight.dy)
      ..moveTo(center.dx, center.dy)
      ..lineTo(bottom.dx, bottom.dy);

    canvas.drawPath(seamPath, seamPaint);
    canvas.drawLine(
      Offset(w * 0.30, h * 0.18),
      Offset(w * 0.70, h * 0.38),
      seamPaint..strokeWidth = w * 0.07,
    );
  }

  @override
  bool shouldRepaint(covariant _PackageCubePainter oldDelegate) =>
      oldDelegate.fillColor != fillColor || oldDelegate.seamColor != seamColor;
}

/// Reusable Yeroo primary yellow pill CTA button.
class YerooPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool showArrow;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final bool fullWidth;

  const YerooPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.showArrow = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
    this.fontSize = 13,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = Material(
      color: YerooColors.vividYellow,
      borderRadius: BorderRadius.circular(YerooRadius.pill),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(YerooRadius.pill),
        child: Padding(
          padding: padding,
          child: Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: YerooTypography.buttonLabel.copyWith(fontSize: fontSize),
              ),
              if (showArrow) ...[
                const SizedBox(width: 6),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: fontSize + 3,
                  color: YerooColors.richBlack,
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return fullWidth ? SizedBox(width: double.infinity, child: child) : child;
  }
}

/// Reusable search input pill field across Home, Restaurant Menu, and Shopping pages.
class YerooSearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSearchTap;
  final VoidCallback? onClear;
  final String hintText;
  final bool showTrailingSearchCircle;
  final bool showBorder;
  final double height;

  const YerooSearchField({
    super.key,
    required this.controller,
    this.focusNode,
    this.onChanged,
    this.onSearchTap,
    this.onClear,
    this.hintText = 'Search food, restaurant or any service...',
    this.showTrailingSearchCircle = true,
    this.showBorder = false,
    this.height = 54,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: YerooColors.white,
        borderRadius: BorderRadius.circular(YerooRadius.pill),
        border: showBorder ? Border.all(color: YerooColors.lightBorder) : null,
        boxShadow: showBorder ? YerooShadows.card : YerooShadows.search,
      ),
      padding: EdgeInsets.only(
        left: 16,
        right: showTrailingSearchCircle ? 6 : 10,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            color: YerooColors.richBlack,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              onSubmitted: (_) => onSearchTap?.call(),
              textInputAction: TextInputAction.search,
              style: YerooTypography.cardTitle.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: YerooTypography.cardSubtitle.copyWith(
                  color: YerooColors.subtleOnLight,
                  fontSize: 13.5,
                ),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              onPressed: onClear,
              icon: const Icon(
                Icons.close_rounded,
                size: 18,
                color: YerooColors.mutedOnLight,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
          if (showTrailingSearchCircle) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onSearchTap,
              child: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: YerooColors.vividYellow,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.search_rounded,
                  color: YerooColors.richBlack,
                  size: 20,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Reusable vertical-yellow-bar section header with optional "See All ->" action.
class YerooSectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  const YerooSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: YerooColors.vividYellow,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: YerooTypography.sectionTitle,
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          InkWell(
            onTap: onActionTap,
            borderRadius: BorderRadius.circular(YerooRadius.pill),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: YerooTypography.buttonLabel.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                      decorationColor: YerooColors.vividYellow,
                      decorationThickness: 2.5,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: YerooColors.vividYellow,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: YerooColors.richBlack,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Reusable white rounded surface card.
class YerooSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final VoidCallback? onTap;

  const YerooSurfaceCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = YerooRadius.lg,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: YerooColors.white,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: YerooColors.lightBorder),
        boxShadow: YerooShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius),
          child: padding != null ? Padding(padding: padding!, child: child) : child,
        ),
      ),
    );
  }
}

/// Reusable quick service/product category tile (used on Home & Shopping pages).
class YerooCategoryCard extends StatelessWidget {
  final String label;
  final Widget icon;
  final bool selected;
  final VoidCallback onTap;
  final double width;

  const YerooCategoryCard({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.width = 72,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        width: width,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? YerooColors.vividYellow : YerooColors.white,
          borderRadius: BorderRadius.circular(YerooRadius.lg),
          border: Border.all(
            color: selected ? YerooColors.vividYellow : YerooColors.lightBorder,
          ),
          boxShadow: selected ? YerooShadows.activeCategory : YerooShadows.card,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: YerooTypography.caption.copyWith(
                color: YerooColors.richBlack,
                fontSize: 11,
                height: 1.1,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reusable horizontal food menu card matching the Restaurant Menu reference image.
class YerooFoodMenuCard extends StatelessWidget {
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final VoidCallback onCardTap;
  final VoidCallback onAddTap;

  const YerooFoodMenuCard({
    super.key,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.onCardTap,
    required this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    final priceLabel = 'ETB ${NumberFormat('#,##0').format(price.round())}';

    return YerooSurfaceCard(
      borderRadius: YerooRadius.lg,
      padding: const EdgeInsets.all(10),
      onTap: onCardTap,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(YerooRadius.md),
            child: Image.network(
              imageUrl,
              width: 114,
              height: 82,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 114,
                height: 82,
                color: YerooColors.richBlack,
                alignment: Alignment.center,
                child: const Icon(
                  Icons.restaurant_menu_rounded,
                  color: YerooColors.vividYellow,
                  size: 28,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YerooTypography.cardTitle.copyWith(fontSize: 15.5),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: YerooTypography.cardSubtitle.copyWith(
                    fontSize: 12,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  priceLabel,
                  style: YerooTypography.cardTitle.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: YerooColors.vividYellow,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onAddTap,
              customBorder: const CircleBorder(),
              child: const SizedBox(
                width: 38,
                height: 38,
                child: Icon(
                  Icons.add_rounded,
                  color: YerooColors.richBlack,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable 2-column shopping product card matching the Shopping reference image.
class YerooProductCard extends StatelessWidget {
  final String name;
  final String description;
  final double price;
  final double rating;
  final String imageUrl;
  final VoidCallback onCardTap;
  final VoidCallback onAddToCartTap;

  const YerooProductCard({
    super.key,
    required this.name,
    required this.description,
    required this.price,
    required this.rating,
    required this.imageUrl,
    required this.onCardTap,
    required this.onAddToCartTap,
  });

  @override
  Widget build(BuildContext context) {
    final priceLabel = 'ETB ${NumberFormat('#,##0').format(price.round())}';

    return YerooSurfaceCard(
      borderRadius: YerooRadius.lg,
      onTap: onCardTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(YerooRadius.md),
              child: Container(
                height: 112,
                width: double.infinity,
                color: YerooColors.lightSurfaceTint,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: YerooColors.richBlack,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.shopping_bag_rounded,
                          color: YerooColors.vividYellow,
                          size: 32,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: YerooColors.vividYellow,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: YerooColors.richBlack,
                              size: 13,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              rating.toStringAsFixed(1),
                              style: YerooTypography.caption.copyWith(
                                color: YerooColors.richBlack,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: YerooTypography.cardTitle.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: YerooTypography.cardSubtitle.copyWith(fontSize: 11.5),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          priceLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: YerooTypography.cardTitle.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Material(
                        color: YerooColors.vividYellow,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: onAddToCartTap,
                          customBorder: const CircleBorder(),
                          child: const SizedBox(
                            width: 36,
                            height: 36,
                            child: Icon(
                              Icons.add_shopping_cart_rounded,
                              color: YerooColors.richBlack,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class YerooNavDestination {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;

  const YerooNavDestination({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
  });
}

/// Fixed bottom navigation bar matching the reference design:
/// Rich Black rounded-top bar, subtle Vivid Yellow curved highlight rim,
/// active Vivid Yellow icon + label + underline indicator, and Cart badge.
class YerooBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<YerooNavDestination> items;

  const YerooBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: YerooColors.white,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -5,
            left: 0,
            right: 0,
            child: Container(
              height: 28,
              decoration: const BoxDecoration(
                color: YerooColors.vividYellow,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: YerooColors.richBlack,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 68,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(items.length, (idx) {
                    final item = items[idx];
                    final selected = idx == currentIndex;
                    final fg = selected
                        ? YerooColors.vividYellow
                        : YerooColors.white.withValues(alpha: 0.88);
                    return Expanded(
                      child: InkWell(
                        onTap: () => onTap(idx),
                        borderRadius: BorderRadius.circular(YerooRadius.md),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Icon(
                                  selected ? item.activeIcon : item.icon,
                                  color: fg,
                                  size: 24,
                                ),
                                if (item.badgeCount > 0)
                                  Positioned(
                                    right: -10,
                                    top: -6,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1.5,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 18,
                                        minHeight: 18,
                                      ),
                                      decoration: BoxDecoration(
                                        color: YerooColors.vividYellow,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: YerooColors.richBlack,
                                          width: 1.5,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        '${item.badgeCount}',
                                        style: YerooTypography.caption.copyWith(
                                          color: YerooColors.richBlack,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w900,
                                          height: 1.0,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.label,
                              style: YerooTypography.caption.copyWith(
                                color: fg,
                                fontSize: 11.5,
                                fontWeight:
                                    selected ? FontWeight.w800 : FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              height: 3,
                              width: selected ? 44 : 0,
                              decoration: BoxDecoration(
                                color: YerooColors.vividYellow,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
