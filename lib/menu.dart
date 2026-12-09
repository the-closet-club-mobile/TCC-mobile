import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/modules/auth/screens/auth_screen.dart';
import 'package:the_closet_club_mobile/modules/chat/screens/chat_screen.dart';
import 'package:the_closet_club_mobile/modules/closet/screens/closet_screen.dart';
import 'package:the_closet_club_mobile/modules/feed/screens/feed_screen.dart';
import 'package:the_closet_club_mobile/modules/swap/screens/swap_screen.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  // Tab yang sedang aktif (0 = Feed, 4 = Account).
  int _index = 0;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      const FeedScreen(),
      const ClosetScreen(),
      const SwapScreen(),
      const ChatScreen(),
      AuthScreen(
        onLoginSuccess: () {
          setState(() => _index = 0);
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final request = context.read<CookieRequest>();
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'The Closet Club',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
      body: IndexedStack(
        index: _index,
        children: [
          _pages[0],
          _pages[1],
          KeyedSubtree(
            key: ValueKey((request.loggedIn, request.jsonData['username'])),
            child: _pages[2],
          ),
          _pages[3],
          KeyedSubtree(
            key: ValueKey((
              'account', request.loggedIn, request.jsonData['username'],
            )),
            child: _pages[4],
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() {
            _index = i;
          });
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dynamic_feed), label: 'Feed'),
          NavigationDestination(icon: Icon(Icons.checkroom), label: 'Closet'),
          NavigationDestination(icon: Icon(Icons.swap_horiz), label: 'Swap'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'Chat'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Account'),
        ],
      ),
    );
  }
}
