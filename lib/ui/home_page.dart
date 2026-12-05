import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/extraction_result.dart';
import '../models/v2ray_config.dart';
import '../services/file_saver_helper.dart';
import '../services/telegram_scraper_service.dart';
import '../services/v2ray_parser.dart';
import '../theme/app_theme.dart';
import 'widgets/channel_input_section.dart';
import 'widgets/config_item_tile.dart';
import 'widgets/config_stats_bar.dart';
import 'widgets/protocol_filter_bar.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final TextEditingController _channelController = TextEditingController(text: 'v2ray_configs');
  int _messageCount = 50;

  final TextEditingController _rawTextController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  final ScrollController _mobileScrollController = ScrollController();
  final ScrollController _resultsScrollController = ScrollController();

  bool _isLoading = false;
  String _statusText = '';
  double _progressValue = 0.0;
  String? _errorMessage;

  ExtractionResult? _extractionResult;
  V2RayProtocol? _selectedProtocolFilter;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _channelController.dispose();
    _rawTextController.dispose();
    _searchController.dispose();
    _mobileScrollController.dispose();
    _resultsScrollController.dispose();
    super.dispose();
  }

  void _resetResultsScroll() {
    if (_resultsScrollController.hasClients) {
      _resultsScrollController.jumpTo(0);
    }
  }

  void _showSnack(String message, {Color? backgroundColor}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// استخراج آنلاین از کانال تلگرام وب
  Future<void> _startChannelExtraction() async {
    final input = _channelController.text.trim();
    if (input.isEmpty) {
      _showSnack('لطفاً آیدی چنل تلگرام را وارد کنید.', backgroundColor: AppTheme.error);
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _statusText = 'در حال برقراری ارتباط...';
      _progressValue = 0.0;
      _extractionResult = null;
      _selectedProtocolFilter = null;
      _searchQuery = '';
      _searchController.clear();
    });

    try {
      final result = await TelegramScraperService.scrapeChannel(
        channelInput: input,
        targetMessageCount: _messageCount,
        onProgress: (scanned, target, status) {
          if (!mounted) return;
          setState(() {
            _progressValue = target > 0 ? (scanned / target).clamp(0.0, 1.0) : 0.0;
            _statusText = status;
          });
        },
      );

      if (!mounted) return;
      setState(() {
        _extractionResult = result;
        _isLoading = false;
      });
      _resetResultsScroll();

      if (result.configs.isEmpty) {
        _showSnack('هیچ کانفیگ معتبری در پیام‌های اخیر این کانال یافت نشد.', backgroundColor: AppTheme.error);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  /// استخراج سریع از متن کپی‌شده (آفلاین)
  void _startTextExtraction() {
    final rawText = _rawTextController.text.trim();
    if (rawText.isEmpty) {
      _showSnack('لطفاً ابتدا متن پیام‌ها یا کانفیگ‌ها را در کادر پیست کنید.', backgroundColor: AppTheme.error);
      return;
    }

    final configs = V2RayParser.extractFromText(rawText);
    if (configs.isEmpty) {
      _showSnack('هیچ لینک یا کانفیگ معتبری در متن وارد شده پیدا نشد.', backgroundColor: AppTheme.error);
      return;
    }

    final uniqueConfigs = <V2RayConfig>[];
    final seen = <String>{};
    for (final c in configs) {
      if (!seen.contains(c.raw)) {
        seen.add(c.raw);
        uniqueConfigs.add(c);
      }
    }

    setState(() {
      _errorMessage = null;
      _selectedProtocolFilter = null;
      _searchQuery = '';
      _searchController.clear();
      _extractionResult = ExtractionResult(
        channelUsername: 'متن مستقیم کپی‌شده',
        channelTitle: 'استخراج مستقیم از متن پیام‌ها',
        totalMessagesScanned: 1,
        configs: uniqueConfigs,
        extractedAt: DateTime.now(),
      );
    });
    _resetResultsScroll();

    _showSnack(
      'تعداد ${uniqueConfigs.length} کانفیگ با موفقیت استخراج شد.',
      backgroundColor: AppTheme.success,
    );
  }

  Future<void> _downloadTxtFile() async {
    if (_extractionResult == null || _extractionResult!.configs.isEmpty) return;

    final content = _extractionResult!.toExportText();
    final filename = 'v2ray_${_extractionResult!.channelUsername}_${DateTime.now().millisecondsSinceEpoch}.txt';

    await FileSaverHelper.downloadTextFile(
      fileName: filename,
      content: content,
    );

    if (mounted) {
      _showSnack('فایل "$filename" با موفقیت دانلود شد.', backgroundColor: AppTheme.success);
    }
  }

  void _copyAllConfigs() {
    if (_extractionResult == null || _extractionResult!.configs.isEmpty) return;

    final allRaw = _extractionResult!.configs.map((c) => c.raw).join('\n');
    Clipboard.setData(ClipboardData(text: allRaw));

    _showSnack('همه ${_extractionResult!.totalConfigs} کانفیگ در کلیپ‌بورد کپی شدند.');
  }

  List<V2RayConfig> _filteredConfigs() {
    if (_extractionResult == null) return [];
    return _extractionResult!.configs.where((cfg) {
      if (_selectedProtocolFilter != null && cfg.protocol != _selectedProtocolFilter) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchName = cfg.name.toLowerCase().contains(query);
        final matchRaw = cfg.raw.toLowerCase().contains(query);
        if (!matchName && !matchRaw) return false;
      }
      return true;
    }).toList();
  }

  Widget _buildHeader(bool isMobile) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: EdgeInsets.all(isMobile ? 8 : 11),
          decoration: BoxDecoration(
            color: AppTheme.primary.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.hub_rounded,
            color: AppTheme.primary,
            size: isMobile ? 22 : 28,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'V2Ray Telegram Web Extractor',
                style: TextStyle(
                  fontSize: isMobile ? 17 : 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'استخراج خودکار کانفیگ‌های V2Ray از کانال‌های عمومی تلگرام',
                style: TextStyle(
                  fontSize: isMobile ? 11 : 13,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTabBar(bool isMobile) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: TabBar(
        controller: _tabController,
        dividerColor: Colors.transparent,
        dividerHeight: 0,
        splashBorderRadius: BorderRadius.circular(10),
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: AppTheme.primary,
          borderRadius: BorderRadius.circular(10),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: AppTheme.textSecondary,
        labelStyle: TextStyle(
          fontFamily: 'Vazirmatn',
          fontWeight: FontWeight.bold,
          fontSize: isMobile ? 12 : 14,
        ),
        tabs: const [
          Tab(
            icon: Icon(Icons.travel_explore_rounded, size: 18),
            text: 'استخراج مستقیم از آیدی چنل',
          ),
          Tab(
            icon: Icon(Icons.paste_rounded, size: 18),
            text: 'استخراج از متن کپی‌شده (آفلاین)',
          ),
        ],
      ),
    );
  }

  Widget _buildTabContent(bool isMobile) {
    return AnimatedBuilder(
      animation: _tabController,
      builder: (context, _) {
        if (_tabController.index == 0) {
          return ChannelInputSection(
            controller: _channelController,
            selectedMessageCount: _messageCount,
            onMessageCountChanged: (count) {
              setState(() => _messageCount = count);
            },
            onSubmit: _startChannelExtraction,
            isLoading: _isLoading,
          );
        }

        return Card(
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 14.0 : 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.paste_rounded, color: AppTheme.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'پیست متن یا پیام‌های چنل',
                      style: TextStyle(
                        fontSize: isMobile ? 14 : 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'اگر دسترسی به تلگرام وب مسدود است، متن پیام‌های چنل را کپی کرده و اینجا پیست کنید تا تمام کانفیگ‌ها استخراج شوند:',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _rawTextController,
                  maxLines: 5,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    hintText: 'Paste telegram messages or configs here (vmess://, vless://, etc.)...',
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: _startTextExtraction,
                  icon: const Icon(Icons.bolt_rounded, size: 20),
                  label: const Text('استخراج کانفیگ‌ها از متن'),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: isMobile ? 12 : 14),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoadingCard(bool isMobile) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            LinearProgressIndicator(
              value: _progressValue > 0 ? _progressValue : null,
              backgroundColor: AppTheme.border,
              valueColor: const AlwaysStoppedAnimation(AppTheme.primary),
              borderRadius: BorderRadius.circular(6),
              minHeight: 6,
            ),
            const SizedBox(height: 12),
            Text(
              _statusText,
              style: TextStyle(
                fontSize: isMobile ? 12 : 13,
                color: AppTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard() {
    return Card(
      color: AppTheme.error.withOpacity(0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppTheme.error.withOpacity(0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline_rounded, color: AppTheme.error, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'راهنمای رفع مشکل ارتباط',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.error,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SelectableText(
                    _errorMessage!,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 12,
                      height: 1.6,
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

  Widget _buildSearchField(bool isMobile) {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'جستجو در کانفیگ‌ها بر اساس نام یا آدرس...',
        prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.textSecondary, size: 20),
        contentPadding: EdgeInsets.symmetric(
          horizontal: isMobile ? 12 : 16,
          vertical: isMobile ? 10 : 12,
        ),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                  _resetResultsScroll();
                },
              )
            : null,
      ),
      onChanged: (val) {
        setState(() => _searchQuery = val);
        _resetResultsScroll();
      },
    );
  }

  /// چیدمان تمام‌صفحه دسکتاپ با ستون نتایج مستقل جهت جلوگیری از پرش اسکرول هنگام فیلتر و جستجو
  Widget _buildDesktopLayout(List<V2RayConfig> displayedConfigs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 20),
      child: Column(
        children: [
          _buildHeader(false),
          const SizedBox(height: 18),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: _buildTabBar(false),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: _extractionResult == null
                ? SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: Column(
                          children: [
                            _buildTabContent(false),
                            if (_isLoading) ...[
                              const SizedBox(height: 16),
                              _buildLoadingCard(false),
                            ],
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 16),
                              _buildErrorCard(),
                            ],
                          ],
                        ),
                      ),
                    ),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ستون راست: فرم ورودی + آمار و دکمه‌های خروجی
                      Expanded(
                        flex: 5,
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            children: [
                              _buildTabContent(false),
                              if (_isLoading) ...[
                                const SizedBox(height: 14),
                                _buildLoadingCard(false),
                              ],
                              if (_errorMessage != null) ...[
                                const SizedBox(height: 14),
                                _buildErrorCard(),
                              ],
                              const SizedBox(height: 14),
                              ConfigStatsBar(
                                result: _extractionResult!,
                                selectedFilter: _selectedProtocolFilter,
                                showFilters: false,
                                onFilterChanged: (filter) {
                                  setState(() => _selectedProtocolFilter = filter);
                                  _resetResultsScroll();
                                },
                                onDownloadTxt: _downloadTxtFile,
                                onCopyAll: _copyAllConfigs,
                              ),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),

                      // ستون چپ: نوار فیلتر پروتکل + جستجو (ثابت در بالا) + لیست اسکرول‌پذیر مستقل
                      Expanded(
                        flex: 7,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ProtocolFilterBar(
                                  result: _extractionResult!,
                                  selectedFilter: _selectedProtocolFilter,
                                  onFilterChanged: (filter) {
                                    setState(() => _selectedProtocolFilter = filter);
                                    _resetResultsScroll();
                                  },
                                ),
                                const SizedBox(height: 12),
                                _buildSearchField(false),
                                const SizedBox(height: 14),
                                Expanded(
                                  child: displayedConfigs.isEmpty
                                      ? const Center(
                                          child: Text(
                                            'هیچ کانفیگی مطابق فیلتر یا جستجوی شما یافت نشد.',
                                            style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                                          ),
                                        )
                                      : Scrollbar(
                                          controller: _resultsScrollController,
                                          thumbVisibility: true,
                                          child: ListView.builder(
                                            controller: _resultsScrollController,
                                            physics: const BouncingScrollPhysics(),
                                            padding: const EdgeInsets.only(left: 6),
                                            itemCount: displayedConfigs.length,
                                            itemBuilder: (context, index) {
                                              return ConfigItemTile(
                                                config: displayedConfigs[index],
                                                index: index + 1,
                                              );
                                            },
                                          ),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  /// چیدمان تک‌ستونه واکنش‌گرا برای موبایل و تبلت
  Widget _buildMobileTabletLayout(bool isMobile, List<V2RayConfig> displayedConfigs) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: Scrollbar(
          controller: _mobileScrollController,
          child: CustomScrollView(
            controller: _mobileScrollController,
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    isMobile ? 12 : 20,
                    isMobile ? 16 : 28,
                    isMobile ? 12 : 20,
                    12,
                  ),
                  child: Column(
                    children: [
                      _buildHeader(isMobile),
                      SizedBox(height: isMobile ? 14 : 20),
                      _buildTabBar(isMobile),
                      const SizedBox(height: 14),
                      _buildTabContent(isMobile),
                      if (_isLoading) ...[
                        const SizedBox(height: 16),
                        _buildLoadingCard(isMobile),
                      ],
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 16),
                        _buildErrorCard(),
                      ],
                      if (_extractionResult != null) ...[
                        const SizedBox(height: 16),
                        ConfigStatsBar(
                          result: _extractionResult!,
                          selectedFilter: _selectedProtocolFilter,
                          onFilterChanged: (filter) {
                            setState(() => _selectedProtocolFilter = filter);
                          },
                          onDownloadTxt: _downloadTxtFile,
                          onCopyAll: _copyAllConfigs,
                        ),
                        const SizedBox(height: 14),
                        _buildSearchField(isMobile),
                      ],
                    ],
                  ),
                ),
              ),
              if (_extractionResult != null) ...[
                if (displayedConfigs.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 30),
                      child: Center(
                        child: Text(
                          'هیچ کانفیگی مطابق فیلتر یا جستجوی شما یافت نشد.',
                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      isMobile ? 12 : 20,
                      0,
                      isMobile ? 12 : 20,
                      40,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          return ConfigItemTile(
                            config: displayedConfigs[index],
                            index: index + 1,
                          );
                        },
                        childCount: displayedConfigs.length,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 600;
    final isDesktop = screenWidth >= 1024;
    final displayedConfigs = _filteredConfigs();

    return Scaffold(
      body: SafeArea(
        child: isDesktop
            ? _buildDesktopLayout(displayedConfigs)
            : _buildMobileTabletLayout(isMobile, displayedConfigs),
      ),
    );
  }
}
