import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show ImageFilter;
import 'package:excel/excel.dart' hide Border;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'data/store.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:image/image.dart' as img;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.instance.init();
  runApp(const MMSApp());
}

String monthKey(DateTime d) => DateFormat('yyyy-MM').format(d);
String money(num n) => '৳${n.toStringAsFixed(2)}';
String dateText(String s) => DateFormat('dd MMM yyyy').format(DateTime.parse(s));


class MMSApp extends StatefulWidget { const MMSApp({super.key}); @override State<MMSApp> createState()=>_MMSAppState(); }
class _MMSAppState extends State<MMSApp> {
  int themeIndex = 0;
  static const themeNames = ['Ocean Blue', 'Midnight Neon', 'Glassy Crystal'];
  @override void initState(){super.initState();_loadTheme();}
  Future<void> _loadTheme() async {
    final prefs=await SharedPreferences.getInstance();
    // The old Pure Black theme used index 1. Keep the saved selection and
    // transparently map it to Midnight Neon without changing user settings.
    final saved=(prefs.getInt('theme_index') ?? 0).clamp(0,2).toInt();
    if(mounted) setState(()=>themeIndex=saved);
  }
  Future<void> cycleTheme() async {
    setState(()=>themeIndex=(themeIndex+1)%3);
    final prefs=await SharedPreferences.getInstance();
    await prefs.setInt('theme_index',themeIndex);
    await prefs.setBool('dark_mode',themeIndex==1);
  }
  ThemeData _buildTheme(){
    final bool midnight=themeIndex==1;
    final bool glass=themeIndex==2;
    const Color neonBg=Color(0xff070b14);
    const Color neonAppBar=Color(0xff0a1020);
    const Color neonSurface=Color(0xff0f1626);
    const Color neonBorder=Color(0xff24324d);
    const Color neonAccent=Color(0xff4de1ff);
    const Color neonText=Color(0xffeaf2ff);
    const Color neonMuted=Color(0xff93a4c3);
    final Color primary=midnight?neonAccent:(glass?const Color(0xff087e9b):const Color(0xff087e9b));
    final Color secondary=midnight?const Color(0xff5cf2b0):(glass?const Color(0xff55c5d8):const Color(0xff00a9c7));
    final Color bg=midnight?neonBg:(glass?const Color(0xffdcecf3):const Color(0xffedf7fb));
    final Color surface=midnight?neonSurface:(glass?const Color(0x99ffffff):const Color(0xddffffff));
    final Color text=midnight?neonText:(glass?const Color(0xff092b45):const Color(0xff092b45));
    final Color muted=midnight?neonMuted:(glass?const Color(0xff456174):const Color(0xff557080));
    final Brightness brightness=midnight?Brightness.dark:Brightness.light;
    final scheme=ColorScheme.fromSeed(seedColor:primary,primary:primary,secondary:secondary,brightness:brightness,surface:surface,onSurface:text).copyWith(
      primary:primary,onPrimary:midnight?const Color(0xff04101c):Colors.white,
      secondary:secondary,onSecondary:midnight?const Color(0xff04101c):Colors.white,
      surface:surface,onSurface:text,error:midnight?const Color(0xffff8585):const Color(0xffba1a1a),
      onError:midnight?const Color(0xff04101c):Colors.white,
    );
    final baseText=ThemeData(brightness:brightness).textTheme;
    final themedText=baseText.apply(bodyColor:text,displayColor:text,fontFamily:midnight?'Inter':null).copyWith(
      displayLarge:baseText.displayLarge?.copyWith(fontFamily:midnight?'Space Grotesk':null,color:text,fontWeight:FontWeight.w700),
      displayMedium:baseText.displayMedium?.copyWith(fontFamily:midnight?'Space Grotesk':null,color:text,fontWeight:FontWeight.w700),
      displaySmall:baseText.displaySmall?.copyWith(fontFamily:midnight?'Space Grotesk':null,color:text,fontWeight:FontWeight.w700),
      headlineLarge:baseText.headlineLarge?.copyWith(fontFamily:midnight?'Space Grotesk':null,color:text,fontWeight:FontWeight.w700),
      headlineMedium:baseText.headlineMedium?.copyWith(fontFamily:midnight?'Space Grotesk':null,color:text,fontWeight:FontWeight.w700),
      headlineSmall:baseText.headlineSmall?.copyWith(fontFamily:midnight?'Space Grotesk':null,color:text,fontWeight:FontWeight.w700),
      titleLarge:baseText.titleLarge?.copyWith(fontFamily:midnight?'Space Grotesk':null,color:text,fontWeight:FontWeight.w700),
      titleMedium:baseText.titleMedium?.copyWith(color:text),titleSmall:baseText.titleSmall?.copyWith(color:text),
      bodyLarge:baseText.bodyLarge?.copyWith(color:text),bodyMedium:baseText.bodyMedium?.copyWith(color:text),bodySmall:baseText.bodySmall?.copyWith(color:muted),
      labelLarge:baseText.labelLarge?.copyWith(color:text),labelMedium:baseText.labelMedium?.copyWith(color:muted),labelSmall:baseText.labelSmall?.copyWith(color:muted),
    );
    final shape=RoundedRectangleBorder(borderRadius:BorderRadius.circular(midnight?8:glass?20:20),side:BorderSide(color:midnight?neonBorder:(glass?Colors.white.withOpacity(.75):primary.withOpacity(.12)),width:1));
    return ThemeData(
      useMaterial3:true,brightness:brightness,colorScheme:scheme,textTheme:themedText,fontFamily:midnight?'Inter':null,canvasColor:glass?const Color(0xfff7fbff):null,
      scaffoldBackgroundColor:glass?Colors.transparent:bg,
      appBarTheme:AppBarTheme(backgroundColor:midnight?neonAppBar:(glass?const Color(0x66ffffff):bg.withOpacity(.92)),foregroundColor:text,elevation:0,scrolledUnderElevation:0,titleTextStyle:TextStyle(fontFamily:midnight?'Space Grotesk':null,fontSize:20,fontWeight:FontWeight.w700,color:text)),
      cardTheme:CardThemeData(color:surface,elevation:glass?2:(midnight?0:5),shadowColor:midnight?Colors.transparent:primary.withOpacity(.16),shape:shape,margin:const EdgeInsets.symmetric(vertical:4)),
      dialogTheme:midnight?DialogThemeData(backgroundColor:surface, surfaceTintColor:Colors.transparent,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(midnight?8:20),side:BorderSide(color:midnight?neonBorder:Colors.transparent,width:midnight?1:0)),titleTextStyle:TextStyle(fontFamily:midnight?'Space Grotesk':null,fontSize:20,fontWeight:FontWeight.w700,color:text),contentTextStyle:TextStyle(fontFamily:'Inter',color:text)):null,
      drawerTheme:midnight?DrawerThemeData(backgroundColor:midnight?neonSurface:(glass?const Color(0xeeffffff):surface),surfaceTintColor:Colors.transparent,shape:const RoundedRectangleBorder(borderRadius:BorderRadius.horizontal(right:Radius.circular(16)))):null,
      navigationDrawerTheme:midnight?NavigationDrawerThemeData(backgroundColor:midnight?neonSurface:surface,indicatorColor:midnight?const Color(0xff12304a):primary.withOpacity(.14),labelTextStyle:WidgetStatePropertyAll(TextStyle(fontFamily:'Inter',color:text))):null,
      navigationBarTheme:NavigationBarThemeData(backgroundColor:midnight?neonSurface:(glass?const Color(0x88ffffff):surface),indicatorColor:midnight?const Color(0xff12304a):primary.withOpacity(.18),labelTextStyle:WidgetStateProperty.resolveWith((states)=>TextStyle(fontFamily:midnight?'Inter':null,color:text,fontWeight:states.contains(WidgetState.selected)?FontWeight.w700:FontWeight.w500)),iconTheme:WidgetStateProperty.resolveWith((states)=>IconThemeData(color:midnight?(states.contains(WidgetState.selected)?neonAccent:neonMuted):text))),
      inputDecorationTheme:midnight?InputDecorationTheme(filled:true,fillColor:neonSurface,hintStyle:const TextStyle(color:neonMuted),labelStyle:const TextStyle(color:neonMuted),prefixIconColor:neonMuted,border:const OutlineInputBorder(borderRadius:BorderRadius.all(Radius.circular(8)),borderSide:BorderSide(color:neonBorder)),enabledBorder:const OutlineInputBorder(borderRadius:BorderRadius.all(Radius.circular(8)),borderSide:BorderSide(color:neonBorder)),focusedBorder:const OutlineInputBorder(borderRadius:BorderRadius.all(Radius.circular(8)),borderSide:BorderSide(color:neonAccent,width:1.4))):InputDecorationTheme(filled:true,fillColor:glass?const Color(0x66ffffff):Colors.white.withOpacity(.85),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14))),
      filledButtonTheme:midnight?FilledButtonThemeData(style:FilledButton.styleFrom(backgroundColor:primary,foregroundColor:midnight?const Color(0xff04101c):Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(midnight?8:12)),textStyle:const TextStyle(fontFamily:'Inter',fontWeight:FontWeight.w700))):null,
      outlinedButtonTheme:midnight?OutlinedButtonThemeData(style:OutlinedButton.styleFrom(foregroundColor:midnight?neonAccent:primary,side:BorderSide(color:midnight?neonBorder:primary.withOpacity(.5)),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8)))):null,
      textButtonTheme:midnight?TextButtonThemeData(style:TextButton.styleFrom(foregroundColor:neonAccent)):null,
      popupMenuTheme:midnight?PopupMenuThemeData(color:surface,textStyle:TextStyle(fontFamily:midnight?'Inter':null,color:text),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(midnight?8:12),side:BorderSide(color:neonBorder))):null,
      dividerTheme:midnight?const DividerThemeData(color:neonBorder):null,
      listTileTheme:midnight?ListTileThemeData(iconColor:neonMuted,textColor:text):null,
      snackBarTheme:midnight?SnackBarThemeData(backgroundColor:neonSurface,contentTextStyle:const TextStyle(fontFamily:'Inter',color:neonText)):null,
      progressIndicatorTheme:midnight?const ProgressIndicatorThemeData(color:neonAccent):null,
    );
  }
  @override Widget build(BuildContext context)=>MaterialApp(title:'MMS',debugShowCheckedModeBanner:false,theme:_buildTheme(),home:Home(onToggleTheme:cycleTheme,themeName:themeNames[themeIndex]));
}

class Home extends StatefulWidget { final VoidCallback onToggleTheme; final String themeName; const Home({super.key,required this.onToggleTheme,required this.themeName}); @override State<Home> createState()=>_HomeState(); }
class _HomeState extends State<Home> {
  DateTime selected = DateTime.now();
  int page = 0;
  String get mk => monthKey(selected);
  final pages = const ['Dashboard','Members','Deposit','Bazar','Meals','Meal Calc','Extras (Bibid)','Monthly Record','Monthly Settlement'];
  final icons = const [Icons.dashboard_outlined,Icons.groups_outlined,Icons.account_balance_wallet_outlined,Icons.shopping_basket_outlined,Icons.restaurant_outlined,Icons.calculate_outlined,Icons.receipt_long_outlined,Icons.table_chart_outlined,Icons.payments_outlined];
  void refresh() => setState((){});
  Future<void> chooseMonth() async { final now=DateTime.now(); final picked=await showDatePicker(context:context,initialDate:selected,firstDate:DateTime(2020),lastDate:DateTime(now.year+5,12,31), helpText:'Choose any date in the month'); if(picked!=null) setState(()=>selected=DateTime(picked.year,picked.month)); }
  @override Widget build(BuildContext context) => Stack(clipBehavior:Clip.none,children:[if(widget.themeName=='Glassy Crystal') Positioned.fill(child:Stack(children:[Container(decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xffdcecf3),Color(0xfff7fbff),Color(0xffd6e7ef)]))),Positioned(top:70,left:-70,child:ImageFiltered(imageFilter:ImageFilter.blur(sigmaX:55,sigmaY:55),child:Container(width:250,height:250,decoration:const BoxDecoration(shape:BoxShape.circle,color:Color(0x8855c5d8))))),Positioned(bottom:100,right:-80,child:ImageFiltered(imageFilter:ImageFilter.blur(sigmaX:65,sigmaY:65),child:Container(width:280,height:280,decoration:const BoxDecoration(shape:BoxShape.circle,color:Color(0x887f9fca)))))])),PopScope<void>(canPop:page==0,onPopInvokedWithResult:(didPop,result){if(!didPop&&page!=0)setState(()=>page=0);},child:Scaffold(backgroundColor:widget.themeName=='Glassy Crystal'?Colors.transparent:null,
    appBar:AppBar(title:Text(pages[page],style:const TextStyle(fontWeight:FontWeight.w700)), actions:[TextButton.icon(onPressed:chooseMonth,icon:const Icon(Icons.calendar_month),label:Text(DateFormat('MMM yyyy').format(selected))),const SizedBox(width:6)]),
    drawer:NavigationDrawer(selectedIndex:page,onDestinationSelected:(i){Navigator.pop(context);setState(()=>page=i);},children:[const Padding(padding:EdgeInsets.fromLTRB(28,20,16,12),child:Text('MEAL MANAGEMENT SYSTEM',style:TextStyle(fontWeight:FontWeight.bold,letterSpacing:1))),for(int i=0;i<pages.length;i++) NavigationDrawerDestination(icon:Icon(icons[i]),label:Text(pages[i])),const Padding(padding:EdgeInsets.fromLTRB(20,8,20,12),child:Divider()),Padding(padding:const EdgeInsets.fromLTRB(20,0,20,8),child:TextButton.icon(onPressed:(){Navigator.pop(context);widget.onToggleTheme();},icon:const Icon(Icons.contrast),label:Text('Change theme · ${widget.themeName}'),style:TextButton.styleFrom(alignment:Alignment.centerLeft))),Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:ListTile(leading:const Icon(Icons.info_outline),title:const Text('About'),subtitle:const Text('App and developer information'),onTap:(){Navigator.pop(context);_showAbout();})),const Padding(padding:EdgeInsets.fromLTRB(28,8,16,4),child:Text('BACKUP & RESTORE',style:TextStyle(fontWeight:FontWeight.bold,letterSpacing:.8))),Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:ListTile(leading:const Icon(Icons.backup_outlined),title:const Text('Export backup'),subtitle:const Text('Save all app data to a file'),onTap:(){Navigator.pop(context);_exportBackup();})),Padding(padding:const EdgeInsets.fromLTRB(16,0,16,12),child:ListTile(leading:const Icon(Icons.restore_outlined),title:const Text('Restore backup'),subtitle:const Text('Replace data from a backup file'),onTap:() async { Navigator.pop(context); await Future<void>.delayed(const Duration(milliseconds: 350)); if (mounted) await _restoreBackup(); })) ]),
    body:FutureBuilder<_Summary>(future:_summary(mk),builder:(c,s){if(!s.hasData)return const Center(child:CircularProgressIndicator()); final sum=s.data!; final pages=[Dashboard(month:mk,selected:selected,summary:sum,onReset:resetMonth,onRefresh:refresh,onNavigate:(i)=>setState(()=>page=i)),MembersPage(month:mk,onRefresh:refresh),EntryPage(month:mk,kind:'deposit',title:'Deposit',members:sum.members,onRefresh:refresh),EntryPage(month:mk,kind:'bazar',title:'Bazar',onRefresh:refresh),MealsPage(month:mk,members:sum.members,onRefresh:refresh),MealCalcPage(month:mk,members:sum.members,onRefresh:refresh),EntryPage(month:mk,kind:'extra',title:'Extras (Bibid)',onRefresh:refresh),MonthlyPage(month:mk,selected:selected,summary:sum,onRefresh:refresh),SettlementPage(month:mk,selected:selected,summary:sum,onRefresh:refresh)]; return AnimatedSwitcher(duration:const Duration(milliseconds:220),switchInCurve:Curves.easeOutCubic,switchOutCurve:Curves.easeInCubic,transitionBuilder:(child,animation)=>FadeTransition(opacity:animation,child:child),child:KeyedSubtree(key:ValueKey<int>(page),child:pages[page]));}),
    bottomNavigationBar:NavigationBar(selectedIndex:page==4?1:page==2?2:0,onDestinationSelected:(i)=>setState(()=>page=[0,4,2][i]),destinations:const [NavigationDestination(icon:Icon(Icons.dashboard_outlined),label:'Home'),NavigationDestination(icon:Icon(Icons.restaurant_outlined),label:'Meals'),NavigationDestination(icon:Icon(Icons.account_balance_wallet_outlined),label:'Deposit')]),
  ))]);
  void _showAbout() {
    final colors = Theme.of(context).colorScheme;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Theme.of(ctx).colorScheme.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [colors.primary, colors.secondary],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(.18),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white54, width: 1.4),
                      ),
                      child: const Icon(
                        Icons.restaurant_menu_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'MEAL MANAGEMENT SYSTEM',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Smart • Simple • Organized',
                      style: TextStyle(
                        color: Colors.white.withOpacity(.9),
                        fontSize: 12,
                        letterSpacing: .5,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ABOUT THE APP',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'A fully functional Meal Management System designed to solve everyday hassles and make meal management easier.',
                      style: TextStyle(fontSize: 13.5, height: 1.55),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _aboutCredit(
                            icon: Icons.auto_awesome_rounded,
                            label: 'CREATED BY',
                            value: 'AI',
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _aboutCredit(
                            icon: Icons.verified_user_outlined,
                            label: 'DIRECTED BY',
                            value: 'MD Ozaer',
                            color: colors.secondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'DEVELOPER DETAILS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: colors.primary.withOpacity(.07),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: colors.primary.withOpacity(.14),
                        ),
                      ),
                      child: Column(
                        children: [
                          _aboutDetail(Icons.person_outline, 'Name', 'MD Ozaer'),
                          const SizedBox(height: 12),
                          _aboutDetail(Icons.school_outlined, 'Department', 'CSE'),
                          const SizedBox(height: 12),
                          _aboutDetail(Icons.groups_outlined, 'Batch', '11'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('CLOSE'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _aboutCredit({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 13),
      decoration: BoxDecoration(
        color: color.withOpacity(.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 7),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: .8,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _aboutDetail(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 19, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Future<void> _exportBackup() async {
    try {
      final path = await Store.instance.createBackupFile();
      await Share.shareXFiles(
        [XFile(path)],
        text: 'MMS full data backup. Keep this file safe to restore your data after reinstalling the app.',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup could not be exported: $e')),
        );
      }
    }
  }

  Future<void> _restoreBackup() async {
    FilePickerResult? picked;
    try {
      // Android's document picker can reject custom extension filters.
      // Use the unrestricted picker, then validate the selected file below.
      picked = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
        withData: false,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open backup file picker: $e')),
        );
      }
      return;
    }
    if (picked == null || picked.files.isEmpty) return;
    final selectedFile = picked.files.single;
    final extension = (selectedFile.extension ??
            selectedFile.name.split('.').last)
        .toLowerCase();
    if (extension != 'db' && extension != 'sqlite') {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a valid MMS backup file (.db or .sqlite).'),
          ),
        );
      }
      return;
    }
    final backupPath = selectedFile.path;
    if (backupPath == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not access the selected backup file.')),
        );
      }
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Restore backup?'),
        content: const Text(
          'This will replace the current app data with the data in the selected backup. '
          'Export your current data first if you may need it later.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await Store.instance.restoreFromBackup(backupPath);
      if (!mounted) return;
      refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup restored successfully.')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup could not be restored: $e')),
        );
      }
    }
  }

  Future<_Summary> _summary(String m) async {
    final mem=await Store.instance.members(m), all=await Store.instance.entries(m);
    double total(String k)=>all.where((e)=>e['kind']==k).fold(0.0,(a,e)=>a+(e['amount'] as num).toDouble());
    final deposits=total('deposit'),bazar=total('bazar'),extras=total('extra'),meals=total('meal');
    return _Summary(members:mem,entries:all,deposits:deposits,bazar:bazar,extras:extras,meals:meals,rate:meals==0?0:bazar/meals);
  }
  Future<void> resetMonth() async { final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Reset monthly records?'),content:Text('This permanently deletes all members, deposits, meals, bazar and extras for ${DateFormat('MMMM yyyy').format(selected)} on this phone. This cannot be undone.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton.tonal(onPressed:()=>Navigator.pop(c,true),child:const Text('Reset month'))])); if(ok==true){await Store.instance.reset(mk);refresh();} }
}

class _Summary { final List<Map<String,dynamic>> members,entries; final double deposits,bazar,extras,meals,rate; _Summary({required this.members,required this.entries,required this.deposits,required this.bazar,required this.extras,required this.meals,required this.rate}); double sumFor(String kind,int id)=>entries.where((e)=>e['kind']==kind&&e['member_id']==id).fold(0.0,(a,e)=>a+(e['amount'] as num).toDouble()); }

class Dashboard extends StatefulWidget {
  final String month; final DateTime selected; final _Summary summary;
  final VoidCallback onReset,onRefresh; final ValueChanged<int> onNavigate;
  const Dashboard({super.key,required this.month,required this.selected,required this.summary,required this.onReset,required this.onRefresh,required this.onNavigate});
  @override State<Dashboard> createState()=>_DashboardState();
}
class _DashboardState extends State<Dashboard> {
  bool _managerPromptChecked=false;
  @override void initState(){super.initState();WidgetsBinding.instance.addPostFrameCallback((_)=>_promptForManager());}
  @override void didUpdateWidget(covariant Dashboard oldWidget){super.didUpdateWidget(oldWidget);if(oldWidget.month!=widget.month){_managerPromptChecked=false;WidgetsBinding.instance.addPostFrameCallback((_)=>_promptForManager());}}
  Future<void> _promptForManager() async {if(_managerPromptChecked||!mounted)return;_managerPromptChecked=true;final name=await Store.instance.managerName(widget.month);if(name.isEmpty&&mounted)await _setManager();}
  Future<void> _setManager() async {
    final existing=await Store.instance.managerName(widget.month);
    if(existing.isNotEmpty){if(mounted)toast(context,'The manager for this month is already set. Reset the month to change it.');return;}
    final ctl=TextEditingController();
    if(!mounted){ctl.dispose();return;}
    final name=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Monthly manager'),content:TextField(controller:ctl,autofocus:true,textCapitalization:TextCapitalization.words,decoration:const InputDecoration(labelText:'Manager name',hintText:'e.g. Rahim')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,ctl.text.trim()),child:const Text('Save'))]));
    ctl.dispose();
    if(name!=null && name.trim().isNotEmpty){await Store.instance.setManagerName(widget.month,name);if(mounted)setState((){});widget.onRefresh();}
  }
  @override Widget build(BuildContext context){final remaining=widget.summary.deposits-widget.summary.bazar-widget.summary.extras;return FutureBuilder<String>(future:Store.instance.managerName(widget.month),builder:(context,managerSnap){final manager=managerSnap.data??'';return ListView(padding:const EdgeInsets.all(16),children:[Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Theme.of(context).colorScheme.primaryContainer,Theme.of(context).colorScheme.secondaryContainer]),borderRadius:BorderRadius.circular(22),border:Border.all(color:Theme.of(context).colorScheme.primary.withOpacity(.16))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(DateFormat('MMMM yyyy').format(widget.selected),style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),const SizedBox(height:4),const Text('Monthly overview'),const SizedBox(height:8),Row(children:[Expanded(child:Text(manager.isEmpty?'Manager: Not set':'Manager: $manager',style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w600))),if(manager.isEmpty) TextButton.icon(onPressed:_setManager,icon:const Icon(Icons.person_add_alt_1,size:17),label:const Text('Set name'))]),const SizedBox(height:8),Text('Meal rate',style:Theme.of(context).textTheme.titleMedium),Text(money(widget.summary.rate),style:Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight:FontWeight.bold))]) ),const SizedBox(height:16),GridView.count(crossAxisCount:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),mainAxisSpacing:10,crossAxisSpacing:10,childAspectRatio:1.55,children:[_tile(context,'Total members','${widget.summary.members.length}',Icons.groups,()=>widget.onNavigate(1)),_tile(context,'Collected money',money(widget.summary.deposits),Icons.payments,()=>widget.onNavigate(2)),_tile(context,'Total bazar',money(widget.summary.bazar),Icons.shopping_basket,()=>widget.onNavigate(3)),_tile(context,'Extras (Bibid)',money(widget.summary.extras),Icons.receipt_long,()=>widget.onNavigate(6)),_tile(context,'Remaining money',money(remaining),Icons.account_balance_wallet,null,color:remaining>=0?Colors.green:Colors.red),_tile(context,'Total meals',widget.summary.meals.toStringAsFixed(1),Icons.restaurant,()=>widget.onNavigate(4))]),const SizedBox(height:20),OutlinedButton.icon(onPressed:widget.onReset,icon:const Icon(Icons.restart_alt),label:const Text('Reset this month'),style:OutlinedButton.styleFrom(foregroundColor:Theme.of(context).brightness==Brightness.dark?const Color(0xffff8585):Colors.red)),const SizedBox(height:10),const Text('Your records are stored locally on this device.')]);});}
  Widget _tile(BuildContext context,String title,String value,IconData icon,VoidCallback? onTap,{Color? color}){final isNeon=Theme.of(context).brightness==Brightness.dark;final isRemaining=title=='Remaining money'&&isNeon;final accent=color??Theme.of(context).colorScheme.primary;final card=Card(color:isRemaining?const Color(0xff0f1b33):null,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(isNeon?8:20),side:BorderSide(color:isNeon?(isRemaining?const Color(0xff4de1ff).withOpacity(.55):const Color(0xff24324d)):Theme.of(context).colorScheme.primary.withOpacity(.12))),shadowColor:isRemaining?const Color(0xff4de1ff).withOpacity(.24):Colors.transparent,elevation:isRemaining?5:0,child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Icon(icon,color:isRemaining?const Color(0xff4de1ff):accent),Text(title,style:TextStyle(fontFamily:'Inter',fontSize:12,color:isNeon?const Color(0xff93a4c3):Theme.of(context).textTheme.bodySmall?.color)),Text(value,style:TextStyle(fontFamily:'Space Grotesk',fontSize:18,fontWeight:FontWeight.bold,color:isRemaining?const Color(0xffeaf2ff):color??Theme.of(context).colorScheme.onSurface),maxLines:1,overflow:TextOverflow.ellipsis)])));return onTap==null?card:GestureDetector(onTap:onTap,behavior:HitTestBehavior.opaque,child:card);}
}

class MembersPage extends StatefulWidget { final String month; final VoidCallback onRefresh; const MembersPage({super.key,required this.month,required this.onRefresh}); @override State<MembersPage> createState()=>_MembersPageState(); }
class _MembersPageState extends State<MembersPage>{final ctl=TextEditingController();@override void dispose(){ctl.dispose();super.dispose();}@override Widget build(BuildContext context)=>FutureBuilder<List<Map<String,dynamic>>>(future:Store.instance.members(widget.month),builder:(c,s){final rows=s.data??[];return ListView(padding:const EdgeInsets.all(16),children:[Row(children:[Expanded(child:TextField(controller:ctl,decoration:const InputDecoration(labelText:'Member name',prefixIcon:Icon(Icons.person_add_alt_1)),textCapitalization:TextCapitalization.words,onSubmitted:(_)=>add())),const SizedBox(width:8),FilledButton(onPressed:add,child:const Text('Add'))]),const SizedBox(height:16),Text('${rows.length} members',style:Theme.of(context).textTheme.titleMedium),const SizedBox(height:8),if(rows.isEmpty)const _Empty('No members yet. Add your first member.'),...rows.map((r)=>Card(child:ListTile(onTap:()=>profile(r),leading:CircleAvatar(child:Text(r['name'].toString().isEmpty?'?':r['name'].toString()[0].toUpperCase())),title:Text(r['name']),subtitle:const Text('Tap to view monthly profile'),trailing:Wrap(spacing:0,children:[IconButton(tooltip:'Edit member',icon:const Icon(Icons.edit_outlined),onPressed:()=>edit(r)),IconButton(tooltip:'Delete member',icon:Icon(Icons.delete_outline,color:Theme.of(context).brightness==Brightness.dark?const Color(0xffff8585):Colors.red),onPressed:()async{final ok=await confirm(context,'Remove member?','This also deletes this member’s deposits and meal entries for this month.');if(ok){await Store.instance.deleteMember(r['id']);widget.onRefresh();setState((){});}})]))))]);});Future<void> add()async{if(ctl.text.trim().isEmpty)return;await Store.instance.addMember(widget.month,ctl.text);ctl.clear();widget.onRefresh();setState((){});}Future<void> edit(Map<String,dynamic> row)async{final c=TextEditingController(text:row['name'].toString());final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Edit member'),content:TextField(controller:c,autofocus:true,decoration:const InputDecoration(labelText:'Member name')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Save'))]));if(ok==true&&c.text.trim().isNotEmpty){await Store.instance.updateMember(row['id'],c.text);widget.onRefresh();setState((){});}c.dispose();}Future<void> profile(Map<String,dynamic> row) async {
  final all = await Store.instance.entries(widget.month);
  final id = row['id'] as int;
  final name = row['name'].toString();
  final mine = all.where((e) => e['member_id'] == id).toList();
  final deposits = mine.where((e) => e['kind'] == 'deposit').fold<double>(0, (a,e) => a + ((e['amount'] as num?)?.toDouble() ?? 0));
  final meals = mine.where((e) => e['kind'] == 'meal').fold<double>(0, (a,e) => a + ((e['amount'] as num?)?.toDouble() ?? 0));
  final bazarRoles = <Map<String,dynamic>>[];
  for (final e in all.where((e) => e['kind'] == 'bazar')) {
    final purchaser = (e['purchaser'] ?? '').toString().trim();
    final companions = (e['accompanied'] ?? '').toString().split(',').map((v) => v.trim().toLowerCase()).where((v) => v.isNotEmpty);
    if (purchaser.toLowerCase() == name.toLowerCase()) bazarRoles.add({...e, '_role': 'Purchaser'});
    if (companions.contains(name.toLowerCase())) bazarRoles.add({...e, '_role': 'Accompanied'});
  }
  if (!mounted) return;
  showDialog<void>(context: context, builder: (ctx) => AlertDialog(
    title: Text('$name · Monthly history'),
    content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Total meals: ${meals.toStringAsFixed(1)}'),
      Text('Total deposit: ${money(deposits)}', style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      const Text('Bazar history', style: TextStyle(fontWeight: FontWeight.bold)),
      if (bazarRoles.isEmpty) const Text('No Bazar history'),
      ...bazarRoles.map((e) {
        final purchaser = (e['purchaser'] ?? '').toString().trim();
        final roleDetail = e['_role'] == 'Purchaser'
            ? 'Purchased by $name'
            : 'Purchased by ${purchaser.isEmpty ? 'another member' : purchaser}';
        return Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(
          '${dateText(e['date'].toString())} · ${e['_role']} · ${money((e['amount'] as num?) ?? 0)} · $roleDetail',
        ));
      }),
      const SizedBox(height: 10),
      const Text('Deposit history', style: TextStyle(fontWeight: FontWeight.bold)),
      if (mine.where((e) => e['kind'] == 'deposit').isEmpty) const Text('No deposits'),
      ...mine.where((e) => e['kind'] == 'deposit').map((e) => Text('${dateText(e['date'].toString())} · ${money((e['amount'] as num?) ?? 0)}')),
    ]))),
    actions: [
      IconButton(tooltip: 'Export personal history PDF', onPressed: () => _exportMemberHistory(name, mine, bazarRoles, deposits, meals), icon: const Icon(Icons.picture_as_pdf)),
      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
    ],
  ));
}

Future<void> _exportMemberHistory(String name, List<Map<String,dynamic>> mine, List<Map<String,dynamic>> bazarRoles, double deposits, double meals) async {
  try {
    final doc = pw.Document();
    final monthLabel = DateFormat('MMMM yyyy').format(DateTime.parse('${widget.month}-01'));
    final rows = <List<String>>[];
    for (final e in mine) {
      rows.add([dateText(e['date'].toString()), e['kind'].toString().toUpperCase(), e['title'].toString(), (e['kind'] == 'meal') ? '${e['amount']}' : 'BDT ${((e['amount'] as num?) ?? 0).toStringAsFixed(2)}']);
    }
    for (final e in bazarRoles) {
      final purchaser = (e['purchaser'] ?? '').toString().trim();
      final details = [
        e['title'].toString(),
        'Purchaser: ${purchaser.isEmpty ? 'Not recorded' : purchaser}',
      ].join(' | ');
      rows.add([dateText(e['date'].toString()), 'BAZAR · ${e['_role']}', details, 'BDT ${((e['amount'] as num?) ?? 0).toStringAsFixed(2)}']);
    }
    rows.sort((a,b) => DateFormat('dd MMM yyyy').parse(a[0]).compareTo(DateFormat('dd MMM yyyy').parse(b[0])));
    doc.addPage(pw.MultiPage(pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(32), build: (_) => [
      pw.Text('MMS / MEAL MANAGEMENT SYSTEM', style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 12),
      pw.Text('PERSONAL MEMBER HISTORY', style: pw.TextStyle(fontSize: 19, color: PdfColors.blueGrey900, fontWeight: pw.FontWeight.bold)),
      pw.Text('$name · $monthLabel', style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
      pw.SizedBox(height: 10), pw.Container(height: 1, color: PdfColors.blueGrey900),
      pw.SizedBox(height: 12),
      pw.Table(border: pw.TableBorder.all(color: PdfColors.grey500, width: .4), children: [
        pw.TableRow(decoration: const pw.BoxDecoration(color: PdfColors.grey200), children: ['Date','Activity','Description','Amount / Meals'].map((v) => pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text(v, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)))).toList()),
        ...rows.map((r) => pw.TableRow(children: r.map((v) => pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text(v, style: pw.TextStyle(fontSize: 8, fontWeight: v.startsWith('BDT ') ? pw.FontWeight.bold : pw.FontWeight.normal)))).toList())),
      ]),
      pw.SizedBox(height: 12),
      pw.Text('TOTAL DEPOSITED: BDT ${deposits.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
      pw.Text('TOTAL MEALS: ${meals.toStringAsFixed(1)}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
    ]));
    final bytes = await doc.save();
    final dir = await getTemporaryDirectory();
    final safeName = name.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
    final file = File(p.join(dir.path, 'MMS_${safeName}_${widget.month}_personal_history.pdf'));
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(file.path)], text: 'MMS personal history for $name');
  } catch (e) {
    if (mounted) toast(context, 'Personal PDF export failed: $e');
  }
}
}

class EntryPage extends StatefulWidget {
  final String month, kind, title;
  final List<Map<String, dynamic>>? members;
  final VoidCallback onRefresh;

  const EntryPage({
    super.key,
    required this.month,
    required this.kind,
    required this.title,
    required this.onRefresh,
    this.members,
  });

  @override
  State<EntryPage> createState() => _EntryPageState();
}

class _EntryPageState extends State<EntryPage> {
  final titleCtl = TextEditingController();
  final amountCtl = TextEditingController();
  final purchaserCtl = TextEditingController();
  late String date;
  int? member;
  String bazarImagePath = '';

  @override
  void initState() {
    super.initState();
    date = _defaultDate(widget.month);
  }

  @override
  void didUpdateWidget(covariant EntryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.month != widget.month) {
      date = _defaultDate(widget.month);
      member = null;
    }
  }

  @override
  void dispose() {
    titleCtl.dispose();
    amountCtl.dispose();
    purchaserCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: Store.instance.entries(widget.month, widget.kind),
        builder: (context, snapshot) {
          final rows = snapshot.data ?? [];
          final members = widget.members ?? [];
          final total = rows.fold<double>(
            0,
            (sum, row) => sum + (row['amount'] as num).toDouble(),
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Align(alignment:Alignment.centerRight,child:Row(mainAxisSize:MainAxisSize.min,children:[IconButton(tooltip:'Export ${widget.title} PDF',onPressed:()=>makeSectionPdf(context,widget.month,widget.kind,rows,members),icon:const Icon(Icons.picture_as_pdf)),IconButton(tooltip:'Export ${widget.title} as images',onPressed:()=>makeSectionImage(context,widget.month,widget.kind,rows,members),icon:const Icon(Icons.image_outlined))])),
              const SizedBox(height: 8),
              if (widget.kind == 'deposit')
                DropdownButtonFormField<int>(
                  value: member,
                  decoration: const InputDecoration(
                    labelText: 'Member',
                    border: OutlineInputBorder(),
                  ),
                  items: members
                      .map((m) => DropdownMenuItem<int>(
                            value: m['id'] as int,
                            child: Text(m['name'].toString()),
                          ))
                      .toList(),
                  onChanged: (value) => setState(() => member = value),
                ),
              if (widget.kind != 'deposit')
                TextField(
                  controller: titleCtl,
                  minLines: widget.kind == 'bazar' ? 4 : 1,
                  maxLines: widget.kind == 'bazar' ? 8 : 1,
                  keyboardType: widget.kind == 'bazar' ? TextInputType.multiline : TextInputType.text,
                  decoration: InputDecoration(
                    alignLabelWithHint: widget.kind == 'bazar',
                    labelText: widget.kind == 'bazar' ? 'Bazar description (one item per line)' : 'Extra description',
                    hintText: null,
                    border: const OutlineInputBorder(),
                  ),
                ),
              if (widget.kind == 'bazar') ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(onPressed: pickBazarImage, icon: const Icon(Icons.image_outlined), label: Text(bazarImagePath.isEmpty ? 'Attach bazar list photo (optional)' : 'Change bazar list photo')),
                if (bazarImagePath.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Row(children:[const Icon(Icons.check_circle,color:Colors.green),const SizedBox(width:8),const Expanded(child:Text('Bazar list photo attached')),TextButton(onPressed:()=>setState(()=>bazarImagePath=''),child:const Text('Remove'))])),
              ],
              if (widget.kind == 'bazar') ...[
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: TextField(
                    controller: purchaserCtl,
                    decoration: const InputDecoration(labelText: 'Purchaser', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person_outline)),
                  ),
                ),
              ],
              if (widget.kind == 'deposit' && members.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Add members first in the Members section.'),
                ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtl,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: true,
                  signed: widget.kind == 'deposit',
                ),
                inputFormatters: [
                  TextInputFormatter.withFunction((oldValue, newValue) {
                    final value = newValue.text;
                    return value.isEmpty ||
                            RegExp(r'^-?\d*\.?\d*$').hasMatch(value)
                        ? newValue
                        : oldValue;
                  }),
                ],
                decoration: InputDecoration(
                  labelText: 'Amount (৳)',
                  helperText: widget.kind == 'deposit' ? 'Use a minus sign to deduct money.' : null,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              _DateField(
                month: widget.month,
                value: date,
                onChanged: (value) => setState(() => date = value),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () => add(members),
                icon: const Icon(Icons.add),
                label: Text('Add ${widget.title} entry'),
              ),
              const SizedBox(height: 20),
              Text(
                'Total: ${money(total)}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              if (widget.kind == 'deposit') ...[
                const SizedBox(height: 20),
                Text(
                  'Individual total deposit',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                if (members.isEmpty)
                  const _Empty('No members to show.'),
                if (members.isNotEmpty)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Member')),
                        DataColumn(label: Text('Total deposit')),
                      ],
                      rows: members.map((m) {
                        final memberTotal = rows
                            .where((e) => e['member_id'] == m['id'])
                            .fold<double>(
                              0,
                              (sum, e) =>
                                  sum + (e['amount'] as num).toDouble(),
                            );
                        return DataRow(cells: [
                          DataCell(Text(m['name'].toString())),
                          DataCell(Text(
                            money(memberTotal),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          )),
                        ]);
                      }).toList(),
                    ),
                  ),
              ],
              const SizedBox(height: 18),
              Text(
                widget.kind == 'deposit'
                    ? 'Deposit history'
                    : widget.kind == 'bazar'
                        ? 'Bazar records'
                        : 'Extras records',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              if (rows.isEmpty)
                const _Empty('No entries for this month.'),
              if (widget.kind == 'deposit') ...[
                if (rows.isNotEmpty)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Date')),
                        DataColumn(label: Text('Member')),
                        DataColumn(label: Text('Amount')),
                        DataColumn(label: Text('Action')),
                      ],
                      rows: rows.map((entry) {
                        final matchingMember = members.where((m) => m['id'] == entry['member_id']).toList();
                        return DataRow(cells: [
                          DataCell(Text(dateText(entry['date'].toString()))),
                          DataCell(Text(matchingMember.isEmpty ? 'Member removed' : matchingMember.first['name'].toString())),
                          DataCell(Text(money(entry['amount']), style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataCell(IconButton(
                            tooltip: 'Delete deposit',
                            icon: Icon(Icons.delete_outline, color: Theme.of(context).brightness==Brightness.dark?const Color(0xffff8585):Colors.red),
                            onPressed: () async {
                              if (await confirm(context, 'Delete deposit?', 'This deposit record will be permanently deleted.')) {
                                await Store.instance.deleteEntry(entry['id']);
                                widget.onRefresh();
                                if (mounted) setState(() {});
                              }
                            },
                          )),
                        ]);
                      }).toList(),
                    ),
                  ),
              ] else ...rows.map((entry) {
                final matchingMember = members
                    .where((m) => m['id'] == entry['member_id'])
                    .toList();
                final isDeposit = widget.kind == 'deposit';
                final isBazar = widget.kind == 'bazar';
                final primary = isDeposit
                    ? (matchingMember.isEmpty
                        ? 'Member removed'
                        : matchingMember.first['name'].toString())
                    : isBazar
                        ? (entry['purchaser'] ?? '').toString().trim().isEmpty
                            ? 'Purchaser not specified'
                            : entry['purchaser'].toString()
                        : entry['title'].toString();

                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Icon(
                        isDeposit
                            ? Icons.payments
                            : isBazar
                                ? Icons.shopping_basket
                                : Icons.receipt_long,
                      ),
                    ),
                    title: Text(primary),
                    subtitle: Text(dateText(entry['date'].toString())),
                    trailing: isDeposit
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                money(entry['amount']),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              IconButton(
                                tooltip: 'Edit',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => edit(entry),
                              ),
                              IconButton(
                                tooltip: 'Delete',
                                icon: Icon(Icons.delete_outline,
                                    color: Theme.of(context).brightness==Brightness.dark?const Color(0xffff8585):Colors.red),
                                onPressed: () async {
                                  if (await confirm(
                                    context,
                                    'Delete entry?',
                                    'This entry will be permanently deleted.',
                                  )) {
                                    await Store.instance
                                        .deleteEntry(entry['id']);
                                    widget.onRefresh();
                                    setState(() {});
                                  }
                                },
                              ),
                            ],
                          )
                        : null,
                    onTap: isDeposit ? null : () => showEntryDetails(entry),
                  ),
                );
              }),
            ],
          );
        },
      );

  Future<void> pickBazarImage() async {
    final result=await FilePicker.platform.pickFiles(type:FileType.image,allowMultiple:false,withData:false);
    if(result==null || result.files.single.path==null)return;
    final source=File(result.files.single.path!);
    final dir=await getApplicationDocumentsDirectory();
    final folder=Directory(p.join(dir.path,'bazar_images'));
    await folder.create(recursive:true);
    final ext=p.extension(source.path).isEmpty?'.jpg':p.extension(source.path);
    final target=File(p.join(folder.path,'bazar_${widget.month}_${DateTime.now().microsecondsSinceEpoch}$ext'));
    await source.copy(target.path);
    if(mounted)setState(()=>bazarImagePath=target.path);
  }

  void showEntryDetails(Map<String, dynamic> entry) {
    final isBazar = widget.kind == 'bazar';
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isBazar ? 'Bazar details' : 'Extra details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Date: ${dateText(entry['date'].toString())}'),
            if (isBazar)
              Text('Purchaser: ${(entry['purchaser'] ?? 'Not specified')}'),
            const SizedBox(height: 10),
            Text(
              isBazar ? 'Description' : 'Item / Description',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(entry['title'].toString()),
            if ((entry['image_path'] ?? '').toString().isNotEmpty && File(entry['image_path'].toString()).existsSync()) ...[const SizedBox(height:10),ClipRRect(borderRadius:BorderRadius.circular(10),child:Image.file(File(entry['image_path'].toString()),height:150,fit:BoxFit.cover))],
            const SizedBox(height: 10),
            Text(
              'Amount: ${money(entry['amount'])}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              edit(entry);
            },
            child: const Text('Edit'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              if (await confirm(
                this.context,
                'Delete entry?',
                'This entry will be permanently deleted.',
              )) {
                await Store.instance.deleteEntry(entry['id']);
                widget.onRefresh();
                setState(() {});
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> edit(Map<String, dynamic> entry) async {
    final title = TextEditingController(text: entry['title'].toString());
    final amount = TextEditingController(
      text: (entry['amount'] as num).toString(),
    );
    final purchaser = TextEditingController(
      text: (entry['purchaser'] ?? '').toString(),
    );
    String picked = entry['date'].toString();

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          title: Text('Edit ${widget.title}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.kind != 'deposit')
                  TextField(controller:title,minLines:widget.kind=='bazar'?4:1,maxLines:widget.kind=='bazar'?8:1,keyboardType:widget.kind=='bazar'?TextInputType.multiline:TextInputType.text,decoration:const InputDecoration(labelText:'Description',alignLabelWithHint:true)),
                if (widget.kind == 'bazar')
                  TextField(
                    controller: purchaser,
                    decoration:
                        const InputDecoration(labelText: 'Purchaser'),
                  ),
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: true,
                    signed: widget.kind == 'deposit',
                  ),
                  inputFormatters: widget.kind == 'deposit'
                      ? [
                          TextInputFormatter.withFunction((oldValue, newValue) {
                            final value = newValue.text;
                            return value.isEmpty ||
                                    RegExp(r'^-?\d*\.?\d*$').hasMatch(value)
                                ? newValue
                                : oldValue;
                          }),
                        ]
                      : [
                          TextInputFormatter.withFunction((oldValue, newValue) {
                            final value = newValue.text;
                            return value.isEmpty ||
                                    RegExp(r'^\d*\.?\d*$').hasMatch(value)
                                ? newValue
                                : oldValue;
                          }),
                        ],
                  decoration: const InputDecoration(labelText: 'Amount'),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final first = DateTime.parse('${widget.month}-01');
                    final last =
                        DateTime(first.year, first.month + 1, 0);
                    final selected = await showDatePicker(
                      context: dialogContext,
                      initialDate: DateTime.parse(picked),
                      firstDate: first,
                      lastDate: last,
                    );
                    if (selected != null) {
                      setDialog(() {
                        picked = DateFormat('yyyy-MM-dd').format(selected);
                      });
                    }
                  },
                  icon: const Icon(Icons.calendar_month),
                  label: Text(dateText(picked)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    final value = double.tryParse(amount.text);
    if (ok == true && value != null && (widget.kind == 'deposit' ? value != 0 : value > 0)) {
      await Store.instance.updateEntry(
        entry['id'],
        widget.kind == 'deposit' ? 'Deposit' : title.text,
        value,
        picked,
        purchaser: purchaser.text,
        imagePath: (entry['image_path'] ?? '').toString(),
      );
      widget.onRefresh();
      setState(() {});
    }
    title.dispose();
    amount.dispose();
    purchaser.dispose();
  }

  Future<void> add(List<Map<String, dynamic>> members) async {
    final amount = double.tryParse(amountCtl.text);
    if (amount == null || (widget.kind == 'deposit' ? amount == 0 : amount <= 0)) {
      toast(context, widget.kind == 'deposit' ? 'Enter a non-zero amount' : 'Enter a valid amount');
      return;
    }
    if (widget.kind == 'deposit' &&
        (member == null || !members.any((m) => m['id'] == member))) {
      toast(context, 'Select a member');
      return;
    }
    if (widget.kind != 'deposit' && titleCtl.text.trim().isEmpty) {
      toast(context, 'Enter a description');
      return;
    }

    await Store.instance.addEntry(
      widget.month,
      widget.kind,
      widget.kind == 'deposit' ? 'Deposit' : titleCtl.text,
      amount,
      date,
      memberId: member,
      purchaser: purchaserCtl.text,
      imagePath: bazarImagePath,
    );
    amountCtl.clear();
    titleCtl.clear();
    purchaserCtl.clear();
    bazarImagePath = '';
    widget.onRefresh();
    setState(() {});
  }
}

class MealsPage extends StatefulWidget {
  final String month;
  final List<Map<String, dynamic>> members;
  final VoidCallback onRefresh;

  const MealsPage({
    super.key,
    required this.month,
    required this.members,
    required this.onRefresh,
  });

  @override
  State<MealsPage> createState() => _MealsPageState();
}

class _MealsPageState extends State<MealsPage> {
  late String date;
  String session = 'Both';
  final Map<int, double> qty = {};
  bool saving = false;

  @override
  void initState() {
    super.initState();
    date = _defaultDate(widget.month);
    _defaults();
  }

  void _defaults() {
    for (final member in widget.members) {
      qty.putIfAbsent(member['id'] as int, () => 1);
    }
  }

  @override
  void didUpdateWidget(covariant MealsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.month != widget.month) {
      date = _defaultDate(widget.month);
      qty.clear();
    }
    _defaults();
  }

  double _value(int id) => qty[id] ?? 1;

  void _change(int id, double delta) {
    setState(() {
      qty[id] = (_value(id) + delta).clamp(0, 70).toDouble();
    });
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: Store.instance.entries(widget.month, 'meal'),
        builder: (context, snapshot) {
          final rows = snapshot.data ?? [];
          final dayRows = rows.where((entry) => entry['date'] == date).toList();
          final existing = <String, Map<int, double>>{
            'Lunch': <int, double>{},
            'Dinner': <int, double>{},
          };

          for (final entry in dayRows) {
            final id = entry['member_id'] as int?;
            final title = entry['title'].toString();
            if (id != null && existing.containsKey(title)) {
              existing[title]![id] =
                  (existing[title]![id] ?? 0) +
                  (entry['amount'] as num).toDouble();
            }
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Align(alignment:Alignment.centerRight,child:Row(mainAxisSize:MainAxisSize.min,children:[IconButton(tooltip:'Export Meals PDF',onPressed:()=>makeSectionPdf(context,widget.month,'meal',rows,widget.members),icon:const Icon(Icons.picture_as_pdf)),IconButton(tooltip:'Export Meals as images',onPressed:()=>makeSectionImage(context,widget.month,'meal',rows,widget.members),icon:const Icon(Icons.image_outlined))])),
              Row(
                children: [
                  const Spacer(),
                  _DateField(
                    month: widget.month,
                    value: date,
                    onChanged: (value) => setState(() => date = value),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'Lunch',
                    label: Text('Lunch'),
                    icon: Icon(Icons.wb_sunny_outlined),
                  ),
                  ButtonSegment(
                    value: 'Dinner',
                    label: Text('Dinner'),
                    icon: Icon(Icons.nightlight_outlined),
                  ),
                  ButtonSegment(
                    value: 'Both',
                    label: Text('Both'),
                    icon: Icon(Icons.restaurant),
                  ),
                ],
                selected: {session},
                onSelectionChanged: (value) =>
                    setState(() => session = value.first),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.members.isEmpty
                          ? null
                          : () => setState(
                              () => qty.updateAll((key, value) => 1),
                            ),
                      icon: const Icon(Icons.select_all),
                      label: const Text('Select All 1'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.members.isEmpty
                          ? null
                          : () => setState(
                              () => qty.updateAll((key, value) => 0),
                            ),
                      icon: const Icon(Icons.clear_all),
                      label: const Text('Clear All 0'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (widget.members.isEmpty)
                const _Empty('Add members first in the Members section.'),
              ...widget.members.map((member) {
                final id = member['id'] as int;
                final value = _value(id);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          child: Text(
                            member['name'].toString().isEmpty
                                ? '?'
                                : member['name']
                                      .toString()[0]
                                      .toUpperCase(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                member['name'].toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Saved today: L ${existing['Lunch']![id] ?? 0}  D ${existing['Dinner']![id] ?? 0}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Decrease by 0.5',
                          onPressed: () => _change(id, -0.5),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        SizedBox(
                          width: 28,
                          child: Text(
                            value.toStringAsFixed(
                              value % 1 == 0 ? 0 : 1,
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Increase by 0.5',
                          onPressed: () => _change(id, 0.5),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: saving || widget.members.isEmpty
                    ? null
                    : () => _save(rows, existing),
                icon: const Icon(Icons.save),
                label: Text(saving ? 'Saving...' : 'Save Daily Meals'),
              ),
              const SizedBox(height: 24),
              Text(
                'Total meals of every member',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              _mealDetailsTable(context, rows),
            ],
          );
        },
      );

  Widget _mealDetailsTable(
    BuildContext context,
    List<Map<String, dynamic>> rows,
  ) {
    if (widget.members.isEmpty) {
      return const _Empty('No members to show.');
    }

    final first = DateTime.parse('${widget.month}-01');
    final days = DateTime(first.year, first.month + 1, 0).day;
    final totals = <int, double>{};

    for (final entry in rows) {
      final id = entry['member_id'] as int?;
      if (id == null) continue;
      totals[id] = (totals[id] ?? 0) +
          (entry['amount'] as num).toDouble();
    }

    String display(double value) => value == 0
        ? ''
        : value.toStringAsFixed(value % 1 == 0 ? 0 : 1);

    final headerStyle = const TextStyle(fontWeight: FontWeight.bold);
    final columns = <DataColumn>[
      DataColumn(label: Text('Member', style: headerStyle)),
      DataColumn(label: Text('Meal', style: headerStyle)),
      for (var day = 1; day <= days; day++)
        DataColumn(
          numeric: true,
          label: Text('$day', style: headerStyle),
        ),
      DataColumn(label: Text('TM', style: headerStyle)),
    ];

    final dataRows = <DataRow>[];
    for (final member in widget.members) {
      final memberId = member['id'] as int;
      for (final mealType in const ['Lunch', 'Dinner']) {
        final cells = <DataCell>[
          DataCell(
            Text(
              mealType == 'Lunch' ? member['name'].toString() : '',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          DataCell(Text(mealType)),
        ];

        for (var day = 1; day <= days; day++) {
          final matchingEntries = rows.where((entry) {
            if (entry['member_id'] != memberId) return false;
            final entryDate = DateTime.tryParse(entry['date'].toString());
            if (entryDate == null || entryDate.day != day) return false;
            final title = entry['title'].toString();
            return mealType == 'Lunch'
                ? title == 'Lunch'
                : title == 'Dinner' || title == 'Meal Calc';
          }).toList();

          final quantity = matchingEntries.fold<double>(
            0,
            (sum, entry) =>
                sum + (entry['amount'] as num).toDouble(),
          );

          cells.add(
            DataCell(
              Text(
                display(quantity),
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontWeight: quantity > 0 ? FontWeight.w600 : FontWeight.normal,
                  color: quantity > 0
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
              ),
              onTap: quantity <= 0
                  ? null
                  : () => _showMealActions(
                        member: member,
                        mealType: mealType,
                        day: day,
                        entries: matchingEntries,
                      ),
            ),
          );
        }

        // TM is the combined monthly total and is shown once per member.
        cells.add(
          DataCell(
            Text(
              mealType == 'Lunch' ? display(totals[memberId] ?? 0) : '',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        );
        dataRows.add(DataRow(cells: cells));
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 13,
        horizontalMargin: 12,
        headingRowHeight: 42,
        dataRowMinHeight: 38,
        dataRowMaxHeight: 42,
        headingTextStyle: headerStyle,
        columns: columns,
        rows: dataRows,
      ),
    );
  }

  Future<void> _showMealActions({
    required Map<String, dynamic> member,
    required String mealType,
    required int day,
    required List<Map<String, dynamic>> entries,
  }) async {
    if (entries.isEmpty || !mounted) return;

    final dateString =
        '${widget.month}-${day.toString().padLeft(2, '0')}';
    final dateLabel = DateFormat('dd MMM yyyy').format(
      DateTime.parse(dateString),
    );

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                member['name'].toString(),
                style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text('$dateLabel · $mealType'),
              const SizedBox(height: 12),
              ...entries.map((entry) {
                final amount = (entry['amount'] as num).toDouble();
                final isMealCalc = entry['title'] == 'Meal Calc';
                return Card(
                  child: ListTile(
                    title: Text(
                      '${amount.toStringAsFixed(amount % 1 == 0 ? 0 : 1)} meals'
                      '${isMealCalc ? ' (Meal Calc)' : ''}',
                    ),
                    subtitle: Text(
                      isMealCalc
                          ? 'Custom Meal Calc entry'
                          : '$mealType entry',
                    ),
                    trailing: Wrap(
                      spacing: 0,
                      children: [
                        IconButton(
                          tooltip: 'Edit meal',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            _editMeal(entry, member);
                          },
                        ),
                        IconButton(
                          tooltip: 'Delete meal',
                          icon: Icon(
                            Icons.delete_outline,
                            color: Theme.of(sheetContext).brightness==Brightness.dark?const Color(0xffff8585):Colors.red,
                          ),
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            _deleteMeal(entry, member, dateLabel, mealType);
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editMeal(
    Map<String, dynamic> entry,
    Map<String, dynamic> member,
  ) async {
    final oldAmount = (entry['amount'] as num).toDouble();
    final controller = TextEditingController(
      text: oldAmount.toString(),
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit meal quantity'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(member['name'].toString()),
            Text('${dateText(entry['date'].toString())} · ${entry['title']}'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Meal quantity',
                hintText: 'Example: 0.5',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    final newAmount = double.tryParse(controller.text.trim());
    controller.dispose();
    if (confirmed != true || newAmount == null || newAmount <= 0) {
      if (confirmed == true && mounted) {
        toast(context, 'Enter a valid meal quantity greater than zero.');
      }
      return;
    }

    final memberId = member['id'] as int;
    final currentTotal = await Store.instance.memberMealTotal(
      widget.month,
      memberId,
    );
    final updatedTotal = currentTotal - oldAmount + newAmount;
    if (updatedTotal > 70.0001) {
      if (mounted) {
        toast(context, '${member['name']} would exceed the 70-meal monthly limit.');
      }
      return;
    }

    await Store.instance.updateEntry(
      entry['id'],
      entry['title'].toString(),
      newAmount,
      entry['date'].toString(),
    );
    widget.onRefresh();
    if (mounted) {
      setState(() {});
      toast(context, 'Meal quantity updated.');
    }
  }

  Future<void> _deleteMeal(
    Map<String, dynamic> entry,
    Map<String, dynamic> member,
    String dateLabel,
    String mealType,
  ) async {
    final amount = (entry['amount'] as num).toDouble();
    final confirmed = await confirm(
      context,
      'Delete meal entry?',
      'Delete ${amount.toStringAsFixed(amount % 1 == 0 ? 0 : 1)} '
      '$mealType meal(s) for ${member['name']} on $dateLabel?',
    );
    if (!confirmed) return;

    // Delete by this exact entry ID, never by member/date alone.
    await Store.instance.deleteEntry(entry['id']);
    widget.onRefresh();
    if (mounted) {
      setState(() {});
      toast(context, 'Meal entry deleted.');
    }
  }

  Future<void> _save(
    List<Map<String, dynamic>> rows,
    Map<String, Map<int, double>> existing,
  ) async {
    setState(() => saving = true);
    try {
      final selected = session == 'Both'
          ? ['Lunch', 'Dinner']
          : [session];

      for (final member in widget.members) {
        final id = member['id'] as int;
        final current = rows
            .where((entry) => entry['member_id'] == id)
            .fold<double>(
              0,
              (sum, entry) =>
                  sum + (entry['amount'] as num).toDouble(),
            );
        final replacing = selected.fold<double>(
          0,
          (sum, type) => sum + (existing[type]![id] ?? 0),
        );
        final proposed = selected.length * _value(id);
        if (current - replacing + proposed > 70.0001) {
          toast(
            context,
            '${member['name']} would exceed the 70-meal monthly limit.',
          );
          return;
        }
      }

      for (final type in selected) {
        final values = <int, double>{
          for (final member in widget.members)
            member['id'] as int: _value(member['id'] as int),
        };
        await Store.instance.saveMealSession(
          widget.month,
          date,
          type,
          values,
        );
      }
      widget.onRefresh();
      if (mounted) {
        setState(() {});
        toast(context, '${selected.join(' and ')} meals saved successfully.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }
}

class MealCalcPage extends StatefulWidget {
  final String month; final List<Map<String, dynamic>> members; final VoidCallback onRefresh;
  const MealCalcPage({super.key, required this.month, required this.members, required this.onRefresh});
  @override State<MealCalcPage> createState() => _MealCalcPageState();
}
class _MealCalcPageState extends State<MealCalcPage> {
  int? memberId; final amountCtl = TextEditingController(); bool saving = false;
  @override void initState() { super.initState(); _setDefaultMember(); }
  void _setDefaultMember() { if (memberId == null && widget.members.isNotEmpty) memberId = widget.members.first['id'] as int; }
  @override void didUpdateWidget(covariant MealCalcPage oldWidget) { super.didUpdateWidget(oldWidget); if (!widget.members.any((m) => m['id'] == memberId)) memberId = widget.members.isEmpty ? null : widget.members.first['id'] as int; }
  @override void dispose() { amountCtl.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Text('Meal Calc', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    const Text('Add any custom meal quantity directly to the selected member’s monthly meal total.'),
    const SizedBox(height: 18),
    DropdownButtonFormField<int>(value: widget.members.any((m) => m['id'] == memberId) ? memberId : null, decoration: const InputDecoration(labelText: 'Select member'), items: widget.members.map((m) => DropdownMenuItem<int>(value: m['id'] as int, child: Text(m['name'].toString()))).toList(), onChanged: (v) => setState(() => memberId = v)),
    const SizedBox(height: 12),
    TextField(controller: amountCtl, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))], decoration: const InputDecoration(labelText: 'Meal quantity', hintText: 'Example: 2.5 or 7')),
    const SizedBox(height: 14),
    FilledButton.icon(onPressed: saving || widget.members.isEmpty ? null : _add, icon: const Icon(Icons.add), label: const Text('Add to total meals')),
  ]);
  Future<void> _add() async {
    final amount = double.tryParse(amountCtl.text.trim());
    if (memberId == null) { toast(context, 'Select a member first.'); return; }
    if (amount == null || amount <= 0) { toast(context, 'Enter a valid meal quantity.'); return; }
    setState(() => saving = true);
    try {
      final current = await Store.instance.memberMealTotal(widget.month, memberId!);
      if (current + amount > 70.0001) { if (mounted) toast(context, 'This member would exceed the 70-meal monthly limit.'); return; }
      // Store as a monthly adjustment on day 1, but exclude it from daily Lunch/Dinner cells.
      await Store.instance.addEntry(widget.month, 'meal', 'Meal Calc', amount, '${widget.month}-01', memberId: memberId);
      amountCtl.clear(); widget.onRefresh(); if (mounted) toast(context, 'Meals added to the member total.');
    } finally { if (mounted) setState(() => saving = false); }
  }
}

class MonthlyPage extends StatefulWidget{final String month;final DateTime selected;final _Summary summary;final VoidCallback onRefresh;const MonthlyPage({super.key,required this.month,required this.selected,required this.summary,required this.onRefresh});@override State<MonthlyPage> createState()=>_MonthlyPageState();}
class _MonthlyPageState extends State<MonthlyPage>{String template='B&W';bool exporting=false;List<_MemberRecord> _rows(){final n=widget.summary.members.length;return widget.summary.members.map((m){final id=m['id'] as int;final dep=widget.summary.sumFor('deposit',id),meal=widget.summary.sumFor('meal',id),cost=meal*widget.summary.rate,share=n==0?0.0:widget.summary.extras/n;return _MemberRecord(m['id'] as int,m['name'].toString(),dep,meal,cost,share,dep-cost-share);}).toList();}
@override Widget build(BuildContext context){final s=widget.summary,rows=_rows();return ListView(padding:const EdgeInsets.all(16),children:[Text(DateFormat('MMMM yyyy').format(widget.selected),style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),const SizedBox(height:6),Text('Meal rate: ${s.rate.toStringAsFixed(2)}'),const SizedBox(height:12),Row(children:[Expanded(child:FilledButton.icon(onPressed:exporting?null:()=>_exportExcel(s,rows),icon:const Icon(Icons.table_view),label:const Text('Export Excel'))),const SizedBox(width:8),Expanded(child:FilledButton.tonalIcon(onPressed:()=>makePdf(context,widget.selected,s,rows,template),icon:const Icon(Icons.picture_as_pdf),label:const Text('Export PDF')))]),const SizedBox(height:12),DropdownButtonFormField<String>(value:template,decoration:const InputDecoration(labelText:'PDF design template'),items:const ['B&W','Arctic Professional','Executive Luxury'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setState(()=>template=v??template)),const SizedBox(height:12),if(rows.isEmpty)const _Empty('Add members and records to see the monthly report.'),SingleChildScrollView(scrollDirection:Axis.horizontal,child:DataTable(columns:const [DataColumn(label:Text('Member')),DataColumn(label:Text('Deposit')),DataColumn(label:Text('Meals')),DataColumn(label:Text('Meal cost')),DataColumn(label:Text('Bibid share')),DataColumn(label:Text('Balance'))],rows:rows.map((r)=>DataRow(cells:[DataCell(Text(r.name)),DataCell(Text(r.deposit.toStringAsFixed(2))),DataCell(Text(r.meals.toStringAsFixed(1))),DataCell(Text(r.cost.toStringAsFixed(2))),DataCell(Text(r.share.toStringAsFixed(2))),DataCell(Text(r.balance < 0 ? '${r.balance.toStringAsFixed(2)} (Due)' : r.balance.toStringAsFixed(2),style:TextStyle(color:r.balance>0?(Theme.of(context).brightness==Brightness.dark?const Color(0xff5cf2b0):Colors.green):r.balance<0?(Theme.of(context).brightness==Brightness.dark?const Color(0xffff8585):Colors.red):Theme.of(context).colorScheme.onSurface,fontWeight:FontWeight.bold)))] )).toList())),const SizedBox(height:18),Text('Calculation notes',style:Theme.of(context).textTheme.titleMedium),const Text('Meal cost = member meals × meal rate. Bibid share = total extras ÷ number of members. Balance = deposit − meal cost − Bibid share. Negative balance: member pays. Positive balance: member receives.')]);}
Future<void> _exportExcel(_Summary s,List<_MemberRecord> rows)async{try{final book=Excel.createExcel();book.rename('Sheet1','Monthly Summary');final summary=book['Monthly Summary'];summary.appendRow([TextCellValue('MMS · MONTHLY SUMMARY')]);summary.appendRow([TextCellValue('Month'),TextCellValue(DateFormat('MMMM yyyy').format(widget.selected))]);summary.appendRow([TextCellValue('Total Meals'),DoubleCellValue(s.meals)]);summary.appendRow([TextCellValue('Total Deposits'),DoubleCellValue(s.deposits)]);summary.appendRow([TextCellValue('Total Bazar'),DoubleCellValue(s.bazar)]);summary.appendRow([TextCellValue('Total Extra / Bibid'),DoubleCellValue(s.extras)]);summary.appendRow([TextCellValue('Meal Rate'),DoubleCellValue(s.rate)]);summary.appendRow([TextCellValue('Member'),TextCellValue('Deposit'),TextCellValue('Meals'),TextCellValue('Meal Cost'),TextCellValue('Bibid Share'),TextCellValue('Balance')]);for(final r in rows){summary.appendRow([TextCellValue(r.name),DoubleCellValue(r.deposit),DoubleCellValue(r.meals),DoubleCellValue(r.cost),DoubleCellValue(r.share),TextCellValue(r.balance < 0 ? '${r.balance.toStringAsFixed(2)} (Due)' : r.balance.toStringAsFixed(2))]);}
final details=book['Member Details'];details.appendRow([TextCellValue('Member'),TextCellValue('Total Meals'),TextCellValue('Total Deposits'),TextCellValue('Meal Cost'),TextCellValue('Bibid Share'),TextCellValue('Balance')]);for(final r in rows){details.appendRow([TextCellValue(r.name),DoubleCellValue(r.meals),DoubleCellValue(r.deposit),DoubleCellValue(r.cost),DoubleCellValue(r.share),TextCellValue(r.balance < 0 ? '${r.balance.toStringAsFixed(2)} (Due)' : r.balance.toStringAsFixed(2))]);}
final meals=book['Meal Records'];meals.appendRow([TextCellValue('Date'),TextCellValue('Member'),TextCellValue('Session'),TextCellValue('Meals')]);for(final e in s.entries.where((e)=>e['kind']=='meal')){final m=s.members.where((m)=>m['id']==e['member_id']).toList();meals.appendRow([TextCellValue(e['date'].toString()),TextCellValue(m.isEmpty?'Removed member':m.first['name'].toString()),TextCellValue(e['title'].toString()),DoubleCellValue((e['amount'] as num).toDouble())]);}
final baz=book['Bazar Records'];baz.appendRow([TextCellValue('Date'),TextCellValue('Purchaser'),TextCellValue('Description'),TextCellValue('Amount')]);for(final e in s.entries.where((e)=>e['kind']=='bazar')){baz.appendRow([TextCellValue(e['date'].toString()),TextCellValue((e['purchaser']??'').toString()),TextCellValue(e['title'].toString()),DoubleCellValue((e['amount'] as num).toDouble())]);}
final extra=book['Extra / Bibid Records'];extra.appendRow([TextCellValue('Date'),TextCellValue('Description'),TextCellValue('Amount')]);for(final e in s.entries.where((e)=>e['kind']=='extra')){extra.appendRow([TextCellValue(e['date'].toString()),TextCellValue(e['title'].toString()),DoubleCellValue((e['amount'] as num).toDouble())]);}
final bytes=book.encode();if(bytes==null)throw Exception('Workbook encoding failed');final dir=await getTemporaryDirectory();final file=File('${dir.path}/MMS_${widget.month}_report.xlsx');await file.writeAsBytes(bytes,flush:true);await Share.shareXFiles([XFile(file.path)],text:'MMS monthly workbook');}catch(e){if(mounted)toast(context,'Excel export failed: $e');}}
}


class SettlementPage extends StatefulWidget {
  final String month;
  final DateTime selected;
  final _Summary summary;
  final VoidCallback onRefresh;

  const SettlementPage({
    super.key,
    required this.month,
    required this.selected,
    required this.summary,
    required this.onRefresh,
  });

  @override
  State<SettlementPage> createState() => _SettlementPageState();
}

class _SettlementPageState extends State<SettlementPage> {
  bool _busy = false;

  List<_MemberRecord> _memberRows() {
    final count = widget.summary.members.length;
    return widget.summary.members.map((member) {
      final id = member['id'] as int;
      final deposit = widget.summary.sumFor('deposit', id);
      final meals = widget.summary.sumFor('meal', id);
      final cost = meals * widget.summary.rate;
      final share = count == 0 ? 0.0 : widget.summary.extras / count;
      return _MemberRecord(
        id,
        member['name'].toString(),
        deposit,
        meals,
        cost,
        share,
        deposit - cost - share,
      );
    }).toList();
  }

  double _sumAction(
    List<Map<String, dynamic>> transactions,
    int memberId,
    String action,
  ) {
    return transactions
        .where((entry) =>
            entry['member_id'] == memberId && entry['action'] == action)
        .fold<double>(
          0,
          (sum, entry) => sum + (entry['amount'] as num).toDouble(),
        );
  }

  Future<void> _record(
    int memberId,
    String memberName,
    String action,
    double maximum,
  ) async {
    if (_busy || maximum <= 0) return;

    final amountController = TextEditingController();
    final monthStart = DateTime.parse('${widget.month}-01');
    final monthEnd = DateTime(monthStart.year, monthStart.month + 1, 0);
    final now = DateTime.now();
    final initialDate =
        now.isBefore(monthStart) || now.isAfter(monthEnd) ? monthStart : now;
    final dateController = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(initialDate),
    );

    final amountText = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          action == 'collect'
              ? 'Collect dues'
              : 'Pay extras',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Member: $memberName'),
            const SizedBox(height: 5),
            Text('Outstanding: ${money(maximum)}'),
            const SizedBox(height: 12),
            TextField(
              controller: amountController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*$')),
              ],
              decoration: const InputDecoration(
                labelText: 'Transaction amount',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: dateController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Transaction date',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_month),
              ),
              onTap: () async {
                final picked = await showDatePicker(
                  context: dialogContext,
                  initialDate: DateTime.now().isBefore(monthStart) ||
                          DateTime.now().isAfter(monthEnd)
                      ? monthStart
                      : DateTime.now(),
                  firstDate: monthStart,
                  lastDate: monthEnd,
                );
                if (picked != null) {
                  dateController.text =
                      DateFormat('yyyy-MM-dd').format(picked);
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, amountController.text.trim()),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    final value = double.tryParse(amountText ?? '');
    if (amountText == null) {
      amountController.dispose();
      dateController.dispose();
      return;
    }
    if (value == null || !value.isFinite || value <= 0) {
      toast(context, 'Enter a valid amount greater than zero.');
      amountController.dispose();
      dateController.dispose();
      return;
    }
    if (value > maximum + 0.000001) {
      toast(context, 'Amount cannot exceed the outstanding amount.');
      amountController.dispose();
      dateController.dispose();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm settlement'),
        content: Text(
          action == 'collect'
              ? 'Collect ${money(value)} from $memberName?'
              : 'Pay ${money(value)} to $memberName?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _busy = true);
      try {
        await Store.instance.addSettlementTransaction(
          widget.month,
          memberId,
          action,
          value,
          dateController.text,
        );
        widget.onRefresh();
        if (mounted) {
          setState(() {});
          toast(
            context,
            action == 'collect'
                ? 'Collection saved.'
                : 'Payment saved.',
          );
        }
      } catch (error) {
        if (mounted) toast(context, 'Could not save settlement: $error');
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }

    amountController.dispose();
    dateController.dispose();
  }

  Future<void> _deleteTransaction(Map<String, dynamic> entry) async {
    if (_busy) return;
    final isCollect = entry['action'] == 'collect';
    final amount = (entry['amount'] as num).toDouble();
    final member = widget.summary.members
        .where((item) => item['id'] == entry['member_id'])
        .toList();
    final name =
        member.isEmpty ? 'Removed member' : member.first['name'].toString();

    final approved = await confirm(
      context,
      'Delete settlement transaction?',
      'Delete ${isCollect ? 'collection' : 'payment'} of ${money(amount)} for $name? The outstanding amount and manager cash will be recalculated.',
    );
    if (!approved || !mounted) return;

    setState(() => _busy = true);
    try {
      await Store.instance.deleteSettlementTransaction(entry['id'] as int);
      widget.onRefresh();
      if (mounted) setState(() {});
    } catch (error) {
      if (mounted) toast(context, 'Could not delete transaction: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadSettlementPdf(
    List<_MemberRecord> rows,
    List<Map<String, dynamic>> transactions,
  ) async {
    try {
      final bytes = await _buildSettlementPdfBytes(
        widget.month,
        widget.summary,
        rows,
        transactions,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _SectionPdfPreviewPage(
            bytes: bytes,
            fileName: 'MMS_${widget.month}_settlement.pdf',
          ),
        ),
      );
    } catch (error) {
      if (mounted) toast(context, 'Settlement PDF preview failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _memberRows();

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: Store.instance.settlementTransactions(widget.month),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Could not load settlement: ${snapshot.error}'));
        }

        final transactions = snapshot.data ?? [];
        final dues = <_SettlementRow>[];
        final extras = <_SettlementRow>[];

        var totalDues = 0.0;
        var totalCollected = 0.0;
        var totalExtras = 0.0;
        var totalPaid = 0.0;

        for (final row in rows) {
          final due = row.balance < 0 ? -row.balance : 0.0;
          final extra = row.balance > 0 ? row.balance : 0.0;
          final collected = _sumAction(transactions, row.id, 'collect');
          final paid = _sumAction(transactions, row.id, 'pay');
          final remainingDue =
              (due - collected).clamp(0.0, double.infinity).toDouble();
          final remainingExtra =
              (extra - paid).clamp(0.0, double.infinity).toDouble();

          totalDues += due;
          totalCollected += collected;
          totalExtras += extra;
          totalPaid += paid;

          if (due > 0 && remainingDue > 0.000001) {
            dues.add(_SettlementRow(
              row: row,
              total: due,
              completed: collected,
              remaining: remainingDue,
            ));
          }
          if (extra > 0 && remainingExtra > 0.000001) {
            extras.add(_SettlementRow(
              row: row,
              total: extra,
              completed: paid,
              remaining: remainingExtra,
            ));
          }
        }

        // Original cash is calculated from the existing monthly ledger.
        // Settlement transactions are added exactly once on top of that base.
        final managerCash =
            widget.summary.deposits -
            widget.summary.bazar -
            widget.summary.extras +
            totalCollected -
            totalPaid;
        final remainingDues =
            (totalDues - totalCollected).clamp(0.0, double.infinity).toDouble();
        final remainingExtras =
            (totalExtras - totalPaid).clamp(0.0, double.infinity).toDouble();

        Widget settlementTable({
          required String heading,
          required List<_SettlementRow> data,
          required String totalHeading,
          required String completedHeading,
          required String action,
        }) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                heading,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (data.isEmpty)
                _Empty(
                  action == 'collect'
                      ? 'No outstanding dues.'
                      : 'No outstanding extras.',
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: [
                      const DataColumn(label: Text('Name')),
                      DataColumn(label: Text(totalHeading)),
                      DataColumn(label: Text(completedHeading)),
                      const DataColumn(label: Text('Action')),
                    ],
                    rows: data.map((item) {
                      return DataRow(cells: [
                        DataCell(Text(item.row.name)),
                        DataCell(Text(money(item.total))),
                        DataCell(Text(money(item.completed))),
                        DataCell(
                          FilledButton.tonal(
                            onPressed: _busy
                                ? null
                                : () => _record(
                                      item.row.id,
                                      item.row.name,
                                      action,
                                      item.remaining,
                                    ),
                            child: Text(
                              action == 'collect' ? 'Collect' : 'Pay',
                            ),
                          ),
                        ),
                      ]);
                    }).toList(),
                  ),
                ),
            ],
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              DateFormat('MMMM yyyy').format(widget.selected),
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'REMAINING CASH',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      money(managerCash),
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Collected: ${money(totalCollected)}  ·  Paid: ${money(totalPaid)}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            settlementTable(
              heading: 'Dues to Collect:',
              data: dues,
              totalHeading: 'Dues',
              completedHeading: 'Collected',
              action: 'collect',
            ),
            const SizedBox(height: 20),
            settlementTable(
              heading: 'Extras to Pay:',
              data: extras,
              totalHeading: 'Extras',
              completedHeading: 'Paid',
              action: 'pay',
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _busy
                  ? null
                  : () => _downloadSettlementPdf(rows, transactions),
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('Download Settlement PDF'),
            ),
            const SizedBox(height: 20),
            Text(
              'Settlement history',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (transactions.isEmpty)
              const _Empty('No settlement transactions yet.')
            else
              ...transactions.map((entry) {
                final member = widget.summary.members
                    .where((item) => item['id'] == entry['member_id'])
                    .toList();
                final name = member.isEmpty
                    ? 'Removed member'
                    : member.first['name'].toString();
                final isCollect = entry['action'] == 'collect';
                final createdAt = (entry['created_at'] ?? '').toString();
                final dateLabel = dateText(entry['date'].toString());
                final timeLabel = DateTime.tryParse(createdAt) == null
                    ? ''
                    : DateFormat('hh:mm a').format(
                        DateTime.parse(createdAt).toLocal(),
                      );
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    isCollect ? Icons.call_received : Icons.call_made,
                    color: isCollect ? Colors.green : Colors.orange,
                  ),
                  title: Text(
                    '${isCollect ? 'Collected from' : 'Paid to'} $name',
                  ),
                  subtitle: Text(
                    timeLabel.isEmpty
                        ? dateLabel
                        : '$dateLabel · $timeLabel',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        money((entry['amount'] as num).toDouble()),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        tooltip: 'Delete transaction',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: _busy
                            ? null
                            : () => _deleteTransaction(entry),
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

class _SettlementRow {
  final _MemberRecord row;
  final double total;
  final double completed;
  final double remaining;

  const _SettlementRow({
    required this.row,
    required this.total,
    required this.completed,
    required this.remaining,
  });
}

Future<Uint8List> _buildSettlementPdfBytes(
  String month,
  _Summary summary,
  List<_MemberRecord> rows,
  List<Map<String, dynamic>> transactions,
) async {
  final selected = DateTime.parse('$month-01');
  final monthLabel = DateFormat('MMMM yyyy').format(selected);
  final generatedAt = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
  final managerName = await Store.instance.managerName(month);
  String pdfSafe(String value) =>
      value.replaceAll(RegExp(r'[^\x20-\x7E]'), '');

  double actionTotal(String action) => transactions
      .where((entry) => entry['action'] == action)
      .fold<double>(
        0,
        (sum, entry) => sum + (entry['amount'] as num).toDouble(),
      );

  double memberAction(int id, String action) => transactions
      .where((entry) =>
          entry['member_id'] == id && entry['action'] == action)
      .fold<double>(
        0,
        (sum, entry) => sum + (entry['amount'] as num).toDouble(),
      );

  final dues = <List<String>>[];
  final extras = <List<String>>[];
  var totalDues = 0.0;
  var totalExtras = 0.0;

  for (final row in rows) {
    final due = row.balance < 0 ? -row.balance : 0.0;
    final extra = row.balance > 0 ? row.balance : 0.0;
    final collected = memberAction(row.id, 'collect');
    final paid = memberAction(row.id, 'pay');
    final remainingDue =
        (due - collected).clamp(0.0, double.infinity).toDouble();
    final remainingExtra =
        (extra - paid).clamp(0.0, double.infinity).toDouble();

    totalDues += due;
    totalExtras += extra;

    if (due > 0 && remainingDue > 0.000001) {
      dues.add([
        pdfSafe(row.name),
        due.toStringAsFixed(2),
        collected.toStringAsFixed(2),
        remainingDue.toStringAsFixed(2),
      ]);
    }
    if (extra > 0 && remainingExtra > 0.000001) {
      extras.add([
        pdfSafe(row.name),
        extra.toStringAsFixed(2),
        paid.toStringAsFixed(2),
        remainingExtra.toStringAsFixed(2),
      ]);
    }
  }

  final collected = actionTotal('collect');
  final paid = actionTotal('pay');
  final remainingDues =
      (totalDues - collected).clamp(0.0, double.infinity).toDouble();
  final remainingExtras =
      (totalExtras - paid).clamp(0.0, double.infinity).toDouble();
  final managerCash =
      summary.deposits -
      summary.bazar -
      summary.extras +
      collected -
      paid;

  pw.Widget sectionTitle(String value) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 16, bottom: 7),
        child: pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      );

  pw.Widget table(List<String> headers, List<List<String>> data) {
    pw.Widget cell(
      String value, {
      bool header = false,
      bool right = false,
    }) =>
        pw.Container(
          alignment:
              right ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
          padding: const pw.EdgeInsets.symmetric(
            horizontal: 6,
            vertical: 6,
          ),
          child: pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight:
                  header ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        );

    return pw.Table(
      border: pw.TableBorder.all(
        color: PdfColors.grey600,
        width: 0.5,
      ),
      children: [
        pw.TableRow(
          children: headers
              .asMap()
              .entries
              .map((entry) => cell(
                    entry.value,
                    header: true,
                    right: entry.key > 0,
                  ))
              .toList(),
        ),
        if (data.isEmpty)
          pw.TableRow(
            children: [
              cell('No outstanding records.'),
              for (var i = 1; i < headers.length; i++) cell('', right: true),
            ],
          )
        else
          ...data.map(
            (row) => pw.TableRow(
              children: row
                  .asMap()
                  .entries
                  .map((entry) => cell(
                        entry.value,
                        right: entry.key > 0,
                      ))
                  .toList(),
            ),
          ),
      ],
    );
  }

  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      pageTheme: pw.PageTheme(
        buildBackground: (_) => pw.Container(color: PdfColors.white),
      ),
      header: (_) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'MEAL MANAGEMENT SYSTEM',
          style: const pw.TextStyle(
            fontSize: 8,
            color: PdfColors.grey700,
          ),
        ),
      ),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.center,
        child: pw.Text(
          '$monthLabel - Page ${ctx.pageNumber} of ${ctx.pagesCount}',
          style: const pw.TextStyle(
            fontSize: 8,
            color: PdfColors.grey700,
          ),
        ),
      ),
      build: (_) => [
        pw.Text(
          'Meal Management System',
          style: pw.TextStyle(
            fontSize: 17,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Monthly Settlement Report',
          style: pw.TextStyle(
            fontSize: 13,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 5),
        pw.Text('Month: $monthLabel'),
        pw.Text('Generated: $generatedAt'),
        if (managerName.isNotEmpty)
          pw.Text('Manager: ${pdfSafe(managerName)}'),
        sectionTitle('Dues to Collect'),
        table(
          ['Name', 'Total Dues', 'Collected', 'Remaining'],
          dues,
        ),
        sectionTitle('Extras to Pay'),
        table(
          ['Name', 'Total Extras', 'Paid', 'Remaining'],
          extras,
        ),
        sectionTitle('Summary'),
        table(
          ['Description', 'Amount'],
          [
            ['Total Dues', totalDues.toStringAsFixed(2)],
            ['Total Collected', collected.toStringAsFixed(2)],
            ['Remaining Dues', remainingDues.toStringAsFixed(2)],
            ['Total Extras', totalExtras.toStringAsFixed(2)],
            ['Total Paid', paid.toStringAsFixed(2)],
            ['Remaining Extras', remainingExtras.toStringAsFixed(2)],
            [
              'Net outstanding settlement',
              (remainingDues - remainingExtras).toStringAsFixed(2),
            ],
            ['Current manager cash balance', managerCash.toStringAsFixed(2)],
          ],
        ),
      ],
    ),
  );

  return doc.save();
}

class _MemberRecord{final int id;final String name;final double deposit,meals,cost,share,balance;_MemberRecord(this.id,this.name,this.deposit,this.meals,this.cost,this.share,this.balance);}

Future<void> makePdf(BuildContext context,DateTime selected,_Summary s,List<_MemberRecord> rows,[String template='B&W'])async{
  final doc=pw.Document();
  final fmt=DateFormat('MMMM yyyy').format(selected);
  final managerName=await Store.instance.managerName(monthKey(selected));
  // Institutional Ledger: restrained, print-friendly styling used by all reports.
  final bool bwTheme = template == 'B&W';
  final accent = bwTheme ? PdfColors.black : (template == 'Executive Luxury' ? PdfColor.fromInt(0xff17243a) : PdfColor.fromInt(0xff087e9b));
  final pale = PdfColors.white;
  final baz=s.entries.where((e)=>e['kind']=='bazar').toList();
  final extras=s.entries.where((e)=>e['kind']=='extra').toList();
  String pdfMoney(num n) => n.toStringAsFixed(2);
  String pdfText(String value) => value
      .replaceAll('×', 'x')
      .replaceAll('−', '-')
      .replaceAll('÷', '/')
      .replaceAll('৳', '')
      .replaceAll('\r\n','\n')
      .replaceAll(RegExp(r'[^\x20-\x7E\n]'), '');
  String memberName(dynamic id){final m=s.members.where((x)=>x['id']==id).toList();return pdfText(m.isEmpty?'Removed member':m.first['name'].toString());}
  String settlement(_MemberRecord r)=>r.balance < 0 ? '${pdfMoney(r.balance)} (Due)' : pdfMoney(r.balance);
  pw.Widget heading(String text)=>pw.Padding(padding:const pw.EdgeInsets.only(top:18,bottom:7),child:pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[pw.Text(text.toUpperCase(),style:pw.TextStyle(fontSize:11,fontWeight:pw.FontWeight.bold,color:accent,letterSpacing:.5)),pw.SizedBox(height:4),pw.Container(height:.7,color:PdfColors.grey400)]));
  pw.Widget infoCard(String label,String value)=>pw.Container(padding:const pw.EdgeInsets.symmetric(horizontal:4,vertical:5),decoration:pw.BoxDecoration(border:pw.Border(bottom:pw.BorderSide(color:bwTheme?PdfColors.black:PdfColors.grey300,width:.4))),child:pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[pw.Text(label,style:pw.TextStyle(fontSize:7.5,color:bwTheme?PdfColors.black:PdfColors.grey700,fontWeight:pw.FontWeight.bold)),pw.SizedBox(height:3),pw.Text(value,style:pw.TextStyle(fontSize:10,fontWeight:pw.FontWeight.bold,color:accent))]));
  pw.Widget dataTable(List<String> headers,List<List<String>> data,{Set<int> boldColumns=const <int>{}}){
    pw.Widget cell(String value,{bool header=false,bool bold=false,bool shaded=false})=>pw.Container(width:double.infinity,padding:const pw.EdgeInsets.symmetric(horizontal:7,vertical:6),color:header?(bwTheme?PdfColors.white:accent):(shaded&&!bwTheme?PdfColors.grey100:PdfColors.white),child:pw.Text(value,style:pw.TextStyle(fontSize:8,color:header?(bwTheme?PdfColors.black:PdfColors.white):PdfColors.black,fontWeight:header||bold?pw.FontWeight.bold:pw.FontWeight.normal)));
    return pw.Table(border:pw.TableBorder.all(color:bwTheme?PdfColors.black:PdfColors.grey300,width:.5),children:[pw.TableRow(children:[for(final h in headers)cell(h,header:true)]),for(var ri=0;ri<data.length;ri++)pw.TableRow(children:[for(var ci=0;ci<data[ri].length;ci++)cell(data[ri][ci],bold:boldColumns.contains(ci),shaded:ri.isOdd)])]);
  }

  final monthDays=DateTime(selected.year,selected.month+1,0).day;

  // Keep Lunch and Dinner separate for every member and date.
  // Meal Calc entries are monthly-only adjustments: include them in TM,
  // but never assign them to a dated Lunch or Dinner cell.
  final lunchAmounts=<String,double>{};
  final dinnerAmounts=<String,double>{};
  final lunchTotals=<int,double>{};
  final dinnerTotals=<int,double>{};
  final calcTotals=<int,double>{};

  for(final entry in s.entries.where((e)=>e['kind']=='meal')){
    final id=entry['member_id'] as int?;
    if(id==null) continue;

    final parsedDate=DateTime.tryParse(entry['date'].toString());
    if(parsedDate==null ||
       parsedDate.year!=selected.year ||
       parsedDate.month!=selected.month) {
      continue;
    }

    final amount=(entry['amount'] as num).toDouble();
    final title=entry['title'].toString();
    final key='$id|${parsedDate.day}';

    if(title=='Meal Calc'){
      calcTotals[id]=(calcTotals[id]??0)+amount;
      continue; // monthly total only; never place this adjustment on a calendar day
    }

    if(title=='Lunch'){
      lunchAmounts[key]=(lunchAmounts[key]??0)+amount;
      lunchTotals[id]=(lunchTotals[id]??0)+amount;
    } else if(title=='Dinner'){
      dinnerAmounts[key]=(dinnerAmounts[key]??0)+amount;
      dinnerTotals[id]=(dinnerTotals[id]??0)+amount;
    }
  }

  String mealValue(double value)=>
      value==0?'':value.toStringAsFixed(value%1==0?0:1);

  final depositTotals=s.members.map((m){final id=m['id'] as int;return [pdfText(m['name'].toString()),pdfMoney(s.sumFor('deposit',id))];}).toList();
  doc.addPage(pw.MultiPage(
    pageFormat:PdfPageFormat.a4,
    margin:const pw.EdgeInsets.fromLTRB(32,34,32,38),
    header:(ctx)=>pw.Container(alignment:pw.Alignment.centerRight,child:pw.Text('MMS - MEAL MANAGEMENT SYSTEM',style:pw.TextStyle(fontSize:8,color:PdfColors.grey600,fontWeight:pw.FontWeight.bold))),
    footer:(ctx)=>pw.Container(alignment:pw.Alignment.center,padding:const pw.EdgeInsets.only(top:8),decoration:const pw.BoxDecoration(border:pw.Border(top:pw.BorderSide(color:PdfColors.grey300))),child:pw.Text('Monthly report - $fmt - Page ${ctx.pageNumber} of ${ctx.pagesCount}',style:pw.TextStyle(fontSize:8,color:PdfColors.grey600))),
    build:(ctx)=>[
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 8),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('MMS  /  MEAL MANAGEMENT SYSTEM',
                style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700,
                    fontWeight: pw.FontWeight.bold, letterSpacing: 1)),
            pw.SizedBox(height: 12),
            pw.Text('MONTHLY MANAGEMENT REPORT',
                style: pw.TextStyle(fontSize: 20, color: accent,
                    fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text(fmt, style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
            pw.SizedBox(height: 5),
            pw.Text('Prepared by: $managerName',
                style: pw.TextStyle(fontSize: 9, color: PdfColors.grey800)),
            pw.SizedBox(height: 9),
            pw.Container(height: 1.2, color: accent),
            pw.SizedBox(height: 5),
            pw.Text('Generated ${DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now())}',
                style: pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600)),
          ],
        ),
      ),
      pw.SizedBox(height:14),
      pw.Table(children:[pw.TableRow(children:[pw.Padding(padding:const pw.EdgeInsets.only(right:5,bottom:6),child:infoCard('TOTAL DEPOSITS',pdfMoney(s.deposits))),pw.Padding(padding:const pw.EdgeInsets.only(left:5,bottom:6),child:infoCard('TOTAL BAZAR',pdfMoney(s.bazar)))]),pw.TableRow(children:[pw.Padding(padding:const pw.EdgeInsets.only(right:5,bottom:6),child:infoCard('EXTRAS / BIBID',pdfMoney(s.extras))),pw.Padding(padding:const pw.EdgeInsets.only(left:5,bottom:6),child:infoCard('MEAL RATE',pdfMoney(s.rate)))]),pw.TableRow(children:[pw.Padding(padding:const pw.EdgeInsets.only(right:5),child:infoCard('TOTAL MEALS',s.meals.toStringAsFixed(1))),pw.Padding(padding:const pw.EdgeInsets.only(left:5),child:infoCard('REMAINING MONEY',pdfMoney(s.deposits-s.bazar-s.extras)))])]),
      heading('INDIVIDUAL TOTAL DEPOSITS'),
      dataTable(['Member','Total deposited'],depositTotals,boldColumns:{1}),
      heading('BAZAR DETAILS'),
      dataTable(['Date','Purchaser','Description','Amount'],baz.map((e)=>[dateText(e['date']),pdfText((e['purchaser']??'').toString()),pdfText(e['title'].toString()),pdfMoney((e['amount'] as num).toDouble())]).toList(),boldColumns:{3}),
      ...baz.where((e)=>(e['image_path']??'').toString().isNotEmpty && File(e['image_path'].toString()).existsSync()).map((e)=>pw.Padding(padding:const pw.EdgeInsets.only(top:8),child:pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[pw.Text('Bazar list photo · ${dateText(e['date'].toString())}',style:pw.TextStyle(fontSize:9,fontWeight:pw.FontWeight.bold)),pw.SizedBox(height:5),pw.Image(pw.MemoryImage(File(e['image_path'].toString()).readAsBytesSync()),height:190,fit:pw.BoxFit.contain)]))),
      heading('EXTRAS / BIBID DETAILS'),
      dataTable(['Date','Item','Amount'],extras.map((e)=>[dateText(e['date']),pdfText(e['title'].toString()),pdfMoney((e['amount'] as num).toDouble())]).toList(),boldColumns:{2}),
    ]
  ));


  // Monthly settlement is intentionally placed on its own dedicated PDF page.
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(32, 38, 32, 38),
    build: (ctx) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Text('MONTHLY SETTLEMENT', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: accent)),
        pw.SizedBox(height: 5),
        pw.Text(fmt, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
        pw.SizedBox(height: 18),
        dataTable(['Member','Deposit','Meals','Meal cost','Bibid share','Balance'], rows.map((r)=>[pdfText(r.name),pdfMoney(r.deposit),r.meals.toStringAsFixed(1),pdfMoney(r.cost),pdfMoney(r.share),settlement(r)]).toList(), boldColumns:{1,3,4,5}),
        pw.SizedBox(height: 16),
        pw.Container(width: double.infinity, padding: const pw.EdgeInsets.symmetric(vertical: 8), decoration: pw.BoxDecoration(color: PdfColors.white, border: bwTheme ? const pw.Border(top: pw.BorderSide(color: PdfColors.black, width: .5), bottom: pw.BorderSide(color: PdfColors.black, width: .5)) : null, borderRadius: bwTheme ? null : pw.BorderRadius.circular(6)), child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Text('Calculation notes', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)), pw.SizedBox(height: 5), pw.Text('Meal cost = member meals x meal rate. Bibid share = total extras divided by number of members. Balance = deposit - meal cost - Bibid share. Negative balance means the member has to pay.', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800))])),
      ],
    ),
  ));

  // Landscape monthly matrix matching the reference layout:
  // Member | Meal | day numbers ... | TM
  // Each member occupies one merged-height cell with Lunch and Dinner rows.
  pw.Widget gridCell(
    String value, {
    bool header = false,
    bool bold = false,
    bool member = false,
  }) {
    return pw.Container(
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: 1, vertical: 4),
      color: header || member ? accent : PdfColors.white,
      child: pw.Text(
        value,
        textAlign: pw.TextAlign.center,
        maxLines: 2,
        overflow: pw.TextOverflow.clip,
        style: pw.TextStyle(
          fontSize: header ? 6.2 : 6.5,
          color: header || member ? PdfColors.white : PdfColors.grey900,
          fontWeight: header || bold || member
              ? pw.FontWeight.bold
              : pw.FontWeight.normal,
        ),
      ),
    );
  }

  final detailColumnWidths = <int, pw.TableColumnWidth>{
    0: const pw.FixedColumnWidth(34),
    for (var day = 1; day <= monthDays; day++)
      day: const pw.FlexColumnWidth(1),
    monthDays + 1: const pw.FixedColumnWidth(28),
  };

  pw.Widget detailTableHeader() => pw.Table(
    border: pw.TableBorder.all(color: PdfColors.grey400, width: .45),
    defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
    columnWidths: detailColumnWidths,
    children: [
      pw.TableRow(
        children: [
          gridCell('Meal', header: true),
          for (var day = 1; day <= monthDays; day++)
            gridCell(day.toString(), header: true),
          gridCell('TM', header: true),
        ],
      ),
    ],
  );

  pw.Widget memberDetailTable(int memberId) {
    final lunchCells = <pw.Widget>[
      gridCell('Lunch'),
      for (var day = 1; day <= monthDays; day++)
        gridCell(mealValue(lunchAmounts['$memberId|$day'] ?? 0)),
      gridCell(mealValue((lunchTotals[memberId] ?? 0) + (dinnerTotals[memberId] ?? 0) + (calcTotals[memberId] ?? 0)), bold: true),
    ];
    final dinnerCells = <pw.Widget>[
      gridCell('Dinner'),
      for (var day = 1; day <= monthDays; day++)
        gridCell(mealValue(dinnerAmounts['$memberId|$day'] ?? 0)),
      // TM is displayed once in the upper cell and visually belongs to this two-row member block.
      gridCell(''),
    ];

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400, width: .45),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      columnWidths: detailColumnWidths,
      children: [
        pw.TableRow(children: lunchCells),
        pw.TableRow(children: dinnerCells),
      ],
    );
  }

  final memberTableRows = <pw.TableRow>[
    pw.TableRow(
      children: [
        gridCell('Member', header: true),
        detailTableHeader(),
      ],
    ),
    for (final member in s.members)
      pw.TableRow(
        children: [
          pw.Container(
            alignment: pw.Alignment.center,
            padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
            color: pale,
            child: pw.Text(
              pdfText(member['name'].toString()),
              textAlign: pw.TextAlign.center,
              maxLines: 3,
              overflow: pw.TextOverflow.clip,
              style: pw.TextStyle(
                fontSize: 7,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey900,
              ),
            ),
          ),
          memberDetailTable(member['id'] as int),
        ],
      ),
  ];

  // Keep the PDF page portrait, but rotate the complete report block
  // (title, month label, headers and table) 90 degrees counter-clockwise.
  // The landscape-sized block is centered so its rotated bounds fit the
  // printable area of a portrait A4 sheet.
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (ctx) => pw.Center(
        child: pw.Transform.rotate(
          angle: -1.5707963267948966,
          child: pw.Container(
            width: PdfPageFormat.a4.height - 36,
            height: PdfPageFormat.a4.width - 28,
            padding: const pw.EdgeInsets.fromLTRB(14, 18, 14, 18),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'TOTAL MEALS OF EVERY MEMBER',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: accent,
                      ),
                    ),
                    pw.Text(
                      fmt,
                      style: const pw.TextStyle(
                        fontSize: 7,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 7),
                pw.Expanded(
                  child: pw.Table(
                    border: pw.TableBorder.all(
                      color: PdfColors.grey400,
                      width: .55,
                    ),
                    defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
                    columnWidths: const <int, pw.TableColumnWidth>{
                      0: pw.FixedColumnWidth(62),
                      1: pw.FlexColumnWidth(),
                    },
                    children: memberTableRows,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  await Printing.layoutPdf(onLayout:(_)=>doc.save(),name:'MMS_${monthKey(selected)}_report.pdf');
}

Future<Uint8List> _buildSectionPdfBytes(
  String month,
  String kind,
  List<Map<String, dynamic>> entries,
  List<Map<String, dynamic>> members,
) async {
  final selected = DateTime.parse('$month-01');
  final fmt = DateFormat('MMMM yyyy').format(selected);
  final manager = await Store.instance.managerName(month);
  final total = entries.fold<double>(
    0,
    (sum, entry) => sum + ((entry['amount'] as num?)?.toDouble() ?? 0),
  );
  final doc = pw.Document();
  final title = kind == 'deposit'
      ? 'DEPOSIT RECORDS'
      : kind == 'bazar'
          ? 'BAZAR RECORDS'
          : kind == 'meal'
              ? 'MEAL RECORDS'
              : 'EXTRAS / BIBID RECORDS';

  String memberName(dynamic id) {
    final found = members.where((member) => member['id'] == id).toList();
    return found.isEmpty ? 'Member removed' : found.first['name'].toString();
  }

  pw.Widget table(List<String> headers, List<List<String>> rows) {
    final headerRow = pw.TableRow(
      children: headers.map((value) {
        return pw.Container(
          color: PdfColors.white,
          padding: const pw.EdgeInsets.all(6),
          child: pw.Text(
            value,
            style: pw.TextStyle(
              color: PdfColors.black,
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
          ),
        );
      }).toList(),
    );

    final dataRows = rows.asMap().entries.map((entry) {
      return pw.TableRow(
        children: entry.value.map((value) {
          return pw.Container(
            color: PdfColors.white,
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.normal,
              ),
            ),
          );
        }).toList(),
      );
    }).toList();

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey500, width: .4),
      children: [headerRow, ...dataRows],
    );
  }

  final List<List<String>> rows;
  if (kind == 'deposit') {
    rows = entries.map((entry) => [
      dateText(entry['date'].toString()),
      memberName(entry['member_id']),
      ((entry['amount'] as num?) ?? 0).toStringAsFixed(2),
    ]).toList();
  } else if (kind == 'bazar') {
    rows = entries.map((entry) => [
      dateText(entry['date'].toString()),
      (entry['purchaser'] ?? '').toString(),
      entry['title'].toString(),
      ((entry['amount'] as num?) ?? 0).toStringAsFixed(2),
    ]).toList();
  } else if (kind == 'meal') {
    rows = members.map((member) {
      final memberId = member['id'];
      final memberMeals = entries.where((entry) => entry['member_id'] == memberId)
          .fold<double>(0, (sum, entry) => sum + ((entry['amount'] as num?)?.toDouble() ?? 0));
      return [member['name'].toString(), memberMeals.toStringAsFixed(1)];
    }).toList();
  } else {
    rows = entries.map((entry) => [
      dateText(entry['date'].toString()),
      entry['title'].toString(),
      ((entry['amount'] as num?) ?? 0).toStringAsFixed(2),
    ]).toList();
  }

  final List<pw.Widget> photoWidgets = [];
  if (kind == 'bazar') {
    for (final entry in entries) {
      final imagePath = (entry['image_path'] ?? '').toString();
      if (imagePath.isNotEmpty && File(imagePath).existsSync()) {
        photoWidgets.add(
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(height: 14),
              pw.Text(
                'Bazar list photo - ${dateText(entry['date'].toString())}',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Image(
                pw.MemoryImage(File(imagePath).readAsBytesSync()),
                height: 220,
                fit: pw.BoxFit.contain,
              ),
            ],
          ),
        );
      }
    }
  }

  final headers = kind == 'deposit'
      ? ['Date', 'Member', 'Amount']
      : kind == 'bazar'
          ? ['Date', 'Purchaser', 'Description', 'Amount']
          : kind == 'meal'
              ? ['Member', 'Total Meals']
              : ['Date', 'Description', 'Amount'];

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      pageTheme: pw.PageTheme(
        buildBackground: (context) => pw.Container(color: PdfColors.white),
      ),
      margin: const pw.EdgeInsets.all(32),
      header: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'MMS - MEAL MANAGEMENT SYSTEM',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.center,
        child: pw.Text(
          '$fmt - Page ${ctx.pageNumber} of ${ctx.pagesCount}',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ),
      build: (ctx) => [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('MMS  /  MEAL MANAGEMENT SYSTEM',
                style: pw.TextStyle(fontSize: 8, color: PdfColors.black,
                    fontWeight: pw.FontWeight.bold, letterSpacing: 1)),
            pw.SizedBox(height: 5),
            pw.Text(title.toUpperCase(),
                style: pw.TextStyle(fontSize: 13, color: PdfColors.black,
                    fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text(fmt, style: pw.TextStyle(fontSize: 8, color: PdfColors.grey800)),
            pw.SizedBox(height: 4),
            pw.Text('Prepared by: ${manager.isEmpty ? 'Not set' : manager}',
                style: pw.TextStyle(fontSize: 8, color: PdfColors.grey800)),
            pw.SizedBox(height: 5),
          ],
        ),
        pw.SizedBox(height: 12),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: PdfColors.grey400, width: .6),
              bottom: pw.BorderSide(color: PdfColors.grey400, width: .6),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(kind == 'meal' ? 'TOTAL MEALS' : 'TOTAL ${kind.toUpperCase()}',
                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold,
                      color: PdfColors.grey800)),
              pw.Text(
                kind == 'meal'
                    ? '${total.toStringAsFixed(1)} meals'
                    : total.toStringAsFixed(2),
                style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold,
                    color: PdfColors.black),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 14),
        if (kind == 'deposit') ...[
          pw.Text('INDIVIDUAL TOTAL DEPOSIT', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.black)),
          pw.SizedBox(height: 6),
          table(['Member', 'Total Deposit'], members.map((m) => [
            m['name'].toString(),
            entries.where((e) => e['member_id'] == m['id']).fold<double>(0, (sum, e) => sum + ((e['amount'] as num?)?.toDouble() ?? 0)).toStringAsFixed(2),
          ]).toList()),
          pw.SizedBox(height: 14),
          pw.Text('DEPOSIT HISTORY', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.black)),
          pw.SizedBox(height: 6),
        ],
        table(headers, rows),
        ...photoWidgets,
      ],
    ),
  );

  return doc.save();
}


Future<void> makeSectionPdf(
  BuildContext context,
  String month,
  String kind,
  List<Map<String, dynamic>> entries,
  List<Map<String, dynamic>> members,
) async {
  try {
    final bytes = await _buildSectionPdfBytes(month, kind, entries, members);
    if (!context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _SectionPdfPreviewPage(
        bytes: bytes,
        fileName: 'MMS_${month}_${kind}_report.pdf',
      ),
    ));
  } catch (error) {
    if (context.mounted) toast(context, 'PDF preview failed: $error');
  }
}

Future<void> makeSectionImage(
  BuildContext context,
  String month,
  String kind,
  List<Map<String, dynamic>> entries,
  List<Map<String, dynamic>> members,
) async {
  try {
    final pdfBytes = await _buildSectionPdfBytes(month, kind, entries, members);
    final rasters = await Printing.raster(pdfBytes, dpi: 144).toList();
    if (rasters.isEmpty) {
      throw Exception('The report did not contain any pages.');
    }

    final imagePages = <Uint8List>[];
    for (final raster in rasters) {
      final rasterBytes = await raster.toPng();
      final decoded = img.decodeImage(rasterBytes);
      if (decoded == null) {
        throw Exception('Could not convert report page to JPEG.');
      }
      // Flatten transparency onto white so JPEG exports never get a black page.
      final whiteBackground = img.Image(width: decoded.width, height: decoded.height);
      img.fill(whiteBackground, color: img.ColorRgb8(255, 255, 255));
      img.compositeImage(whiteBackground, decoded);
      imagePages.add(Uint8List.fromList(img.encodeJpg(whiteBackground, quality: 92)));
    }

    if (!context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _SectionImagePreviewPage(
        pages: imagePages,
        month: month,
        kind: kind,
      ),
    ));
  } catch (error) {
    if (context.mounted) toast(context, 'Image preview failed: $error');
  }
}

class _SectionPdfPreviewPage extends StatelessWidget {
  final Uint8List bytes;
  final String fileName;
  const _SectionPdfPreviewPage({required this.bytes, required this.fileName});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('PDF Preview')),
    body: PdfPreview(
      pdfFileName: fileName,
      build: (_) async => bytes,
      allowPrinting: true,
      allowSharing: true,
      canChangePageFormat: false,
      canChangeOrientation: false,
    ),
  );
}

class _SectionImagePreviewPage extends StatefulWidget {
  final List<Uint8List> pages;
  final String month;
  final String kind;
  const _SectionImagePreviewPage({
    required this.pages,
    required this.month,
    required this.kind,
  });

  @override
  State<_SectionImagePreviewPage> createState() => _SectionImagePreviewPageState();
}

class _SectionImagePreviewPageState extends State<_SectionImagePreviewPage> {
  int currentPage = 0;
  bool busy = false;

  Future<void> _saveImages() async {
    setState(() => busy = true);
    var savedCount = 0;
    try {
      for (var index = 0; index < widget.pages.length; index++) {
        final pageNumber = (index + 1).toString().padLeft(2, '0');
        final savedPath = await FilePicker.platform.saveFile(
          dialogTitle: 'Save report image page ${index + 1} of ${widget.pages.length}',
          fileName: 'MMS_${widget.month}_${widget.kind}_report_$pageNumber.jpg',
          type: FileType.custom,
          allowedExtensions: ['jpg', 'jpeg'],
          bytes: widget.pages[index],
        );
        if (savedPath == null) break;
        savedCount++;
      }
      if (!mounted) return;
      if (savedCount == widget.pages.length) {
        toast(context, 'All $savedCount report image page(s) saved.');
      } else if (savedCount > 0) {
        toast(context, '$savedCount of ${widget.pages.length} report image page(s) saved.');
      } else {
        toast(context, 'Image save cancelled.');
      }
    } catch (error) {
      if (mounted) toast(context, 'Image save failed: $error');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _shareImages() async {
    setState(() => busy = true);
    try {
      final directory = await getTemporaryDirectory();
      final files = <XFile>[];
      for (var index = 0; index < widget.pages.length; index++) {
        final pageNumber = (index + 1).toString().padLeft(2, '0');
        final file = File(p.join(directory.path,
            'MMS_${widget.month}_${widget.kind}_report_$pageNumber.jpg'));
        await file.writeAsBytes(widget.pages[index], flush: true);
        files.add(XFile(file.path));
      }
      await Share.shareXFiles(files, text: 'MMS ${widget.kind} report - ${widget.month}');
    } catch (error) {
      if (mounted) toast(context, 'Image sharing failed: $error');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Image Preview (${currentPage + 1}/${widget.pages.length})')),
    body: PageView.builder(
      itemCount: widget.pages.length,
      onPageChanged: (index) => setState(() => currentPage = index),
      itemBuilder: (_, index) => InteractiveViewer(
        minScale: 0.5,
        maxScale: 4,
        child: Center(
          child: Image.memory(widget.pages[index], fit: BoxFit.contain),
        ),
      ),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Expanded(child: OutlinedButton.icon(
            onPressed: busy ? null : _saveImages,
            icon: const Icon(Icons.download),
            label: const Text('Save images'),
          )),
          const SizedBox(width: 12),
          Expanded(child: FilledButton.icon(
            onPressed: busy ? null : _shareImages,
            icon: const Icon(Icons.share),
            label: const Text('Share images'),
          )),
        ]),
      ),
    ),
  );
}

String _defaultDate(String month){final now=DateTime.now();return DateFormat('yyyy-MM-dd').format(month==monthKey(now)?now:DateTime.parse('$month-01'));}
class _DateField extends StatelessWidget{final String month,value;final ValueChanged<String> onChanged;const _DateField({required this.month,required this.value,required this.onChanged});@override Widget build(BuildContext context)=>InkWell(onTap:()async{final first=DateTime.parse('$month-01');final last=DateTime(first.year,first.month+1,0);final d=await showDatePicker(context:context,initialDate:DateTime.parse(value),firstDate:first,lastDate:last);if(d!=null)onChanged(DateFormat('yyyy-MM-dd').format(d));},child:InputDecorator(decoration:const InputDecoration(labelText:'Date',border:OutlineInputBorder(),suffixIcon:Icon(Icons.calendar_today)),child:Text(dateText(value))));}
class _Empty extends StatelessWidget{final String text;const _Empty(this.text);@override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.symmetric(vertical:28),child:Center(child:Text(text,textAlign:TextAlign.center,style:TextStyle(color:Theme.of(context).textTheme.bodySmall?.color))));}
Future<bool> confirm(BuildContext c,String title,String msg)async=>(await showDialog<bool>(context:c,builder:(x)=>AlertDialog(title:Text(title),content:Text(msg),actions:[TextButton(onPressed:()=>Navigator.pop(x,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(x,true),child:const Text('Delete'))])))??false;
void toast(BuildContext c,String s)=>ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(s)));
