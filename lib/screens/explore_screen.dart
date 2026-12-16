import 'package:flutter/material.dart';
import 'package:kopi_nusantara/data/coffe_data.dart';
import 'package:kopi_nusantara/models/coffe_model.dart';
import 'package:kopi_nusantara/screens/detail_screen.dart';
import 'package:kopi_nusantara/widgets/category_chip.dart';
import 'package:kopi_nusantara/widgets/search_bar_widget.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  static const _background = Color(0xFFFAF6F0);
  static const _brown = Color(0xFF603522);
  static const _muted = Color(0xFF8C6B55);

  final _searchController = TextEditingController();
  String _query = '';
  String _region = 'Semua';
  String? _flavor;
  String? _process;

  final List<String> _regions = const [
    'Semua',
    'Sumatera',
    'Sulawesi',
    'Bali & Nusa',
    'Jawa',
    'Papua',
  ];
  final List<String> _flavors = const [
    'Semua rasa',
    'Cokelat',
    'Floral',
    'Rempah',
    'Kacang',
    'Earthy',
  ];
  final List<String> _processes = const [
    'Semua proses',
    'Washed',
    'Full Washed',
    'Wet Hulled',
    'Natural / Standard',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _normalized(String value) => value.toLowerCase().trim();

  bool _matchesRegion(Coffee coffee) {
    switch (_region) {
      case 'Sumatera':
        return [
          'Aceh',
          'Sumatera',
          'Lampung',
        ].any((place) => coffee.province.contains(place));
      case 'Sulawesi':
        return coffee.province.contains('Sulawesi');
      case 'Bali & Nusa':
        return coffee.province.contains('Bali') ||
            coffee.province.contains('Nusa');
      case 'Jawa':
        return coffee.province.contains('Jawa');
      case 'Papua':
        return coffee.province.contains('Papua');
      default:
        return true;
    }
  }

  bool _matchesFlavor(Coffee coffee) {
    if (_flavor == null) return true;
    const aliases = {
      'Cokelat': ['chocolate'],
      'Floral': ['floral'],
      'Rempah': ['spicy'],
      'Kacang': ['nutty'],
      'Earthy': ['earthy'],
    };
    final terms = aliases[_flavor] ?? [_normalized(_flavor!)];
    return coffee.flavors.any(
          (flavor) => terms.any((term) => _normalized(flavor).contains(term)),
    );
  }

  List<Coffee> get _filteredCoffee => coffeeList.where((coffee) {
    final query = _normalized(_query);
    final matchesQuery =
        query.isEmpty ||
            _normalized(coffee.name).contains(query) ||
            _normalized(coffee.region).contains(query) ||
            _normalized(coffee.province).contains(query);
    final matchesProcess = _process == null || coffee.process == _process;
    return matchesQuery &&
        _matchesRegion(coffee) &&
        _matchesFlavor(coffee) &&
        matchesProcess;
  }).toList();

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _query = '';
      _region = 'Semua';
      _flavor = null;
      _process = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final coffees = _filteredCoffee;
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const Text(
                    'RAGAM RASA INDONESIA',
                    style: TextStyle(
                      color: Color(0xFFB66B2C),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Jelajah Kopi',
                    style: TextStyle(
                      color: Color(0xFF2E1D16),
                      fontSize: 28,
                      height: 1.05,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Kenali kopi daerah, satu seduhan dalam satu waktu.',
                    style: TextStyle(color: _muted, fontSize: 11),
                  ),
                  const SizedBox(height: 18),
                  SearchBarWidget(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _regions.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 7),
                      itemBuilder: (context, index) {
                        final region = _regions[index];
                        return CategoryChip(
                          label: region,
                          isSelected: _region == region,
                          onTap: () => setState(() => _region = region),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildFilterPanel(),
                  const SizedBox(height: 14),
                  Text(
                    '${coffees.length} kopi ditemukan',
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                  const SizedBox(height: 9),
                ]),
              ),
            ),
            if (coffees.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.coffee_outlined,
                          color: Color(0xFFB99B82),
                          size: 42,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Kopi belum ditemukan',
                          style: TextStyle(
                            color: _brown,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextButton(
                          onPressed: _resetFilters,
                          child: const Text('Reset filter'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    mainAxisExtent: 244,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                        (context, index) => _CoffeeCard(coffee: coffees[index]),
                    childCount: coffees.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5EDE3),
        border: Border.all(color: const Color(0xFFE8D8C8)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'KARAKTER KOPI',
                    style: TextStyle(
                      color: Color(0xFFB66B2C),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Saring sesuai selera',
                    style: TextStyle(
                      color: Color(0xFF3C261B),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: _resetFilters,
                style: TextButton.styleFrom(
                  foregroundColor: _brown,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(34, 28),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Reset', style: TextStyle(fontSize: 10)),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: _flavors.map((flavor) {
              final selected = flavor == 'Semua rasa'
                  ? _flavor == null
                  : _flavor == flavor;
              return _SmallFilterChip(
                label: flavor,
                selected: selected,
                onTap: () => setState(() {
                  _flavor = flavor == 'Semua rasa' ? null : flavor;
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 9),
          Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFCF8),
              border: Border.all(color: const Color(0xFFE4D1BE)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                value: _process,
                isExpanded: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down,
                  color: _brown,
                  size: 18,
                ),
                style: const TextStyle(color: _muted, fontSize: 10),
                hint: const Text(
                  'PENGOLAHAN',
                  style: TextStyle(color: _muted, fontSize: 9),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Semua proses'),
                  ),
                  ..._processes
                      .skip(1)
                      .map(
                        (process) => DropdownMenuItem<String?>(
                      value: process,
                      child: Text(process),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => _process = value),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallFilterChip extends StatelessWidget {
  const _SmallFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFEEDCC7) : const Color(0xFFFFFCF8),
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: selected
                  ? const Color(0xFFB66B2C)
                  : const Color(0xFFE4D1BE),
            ),
          ),
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF654733), fontSize: 9),
          ),
        ),
      ),
    );
  }
}

class _CoffeeCard extends StatelessWidget {
  const _CoffeeCard({required this.coffee});

  final Coffee coffee;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFFDF9),
      borderRadius: BorderRadius.circular(13),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => DetailScreen(coffee: coffee)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
              child: Container(
                height: 112,
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFE4D1BE),
                    width: 1,
                  ),
                ),
                child: Image.asset(
                  coffee.image,
                  fit: BoxFit.contain,
                  alignment: Alignment.center,
                  errorBuilder: (_, __, ___) => Container(
                    color: const Color(0xFF4A3328),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.coffee,
                      color: Colors.white70,
                      size: 35,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            coffee.province.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF9C6135),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFE8D8C8)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            coffee.variety.toUpperCase(),
                            style: const TextStyle(
                              color: Color(0xFF8C6B55),
                              fontSize: 7,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      coffee.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF332119),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 11,
                          color: Color(0xFF8C6B55),
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            coffee.region,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF806A59),
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Wrap(
                      spacing: 4,
                      children: coffee.flavors
                          .take(2)
                          .map(
                            (flavor) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4EADF),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            flavor,
                            style: const TextStyle(
                              color: Color(0xFF75543D),
                              fontSize: 8,
                            ),
                          ),
                        ),
                      )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}