import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(title: 'MoveGo'),
    );
  }
}
class CoreLogic{
  static final CoreLogic _instance = CoreLogic._internal();
  factory CoreLogic() => _instance;
  CoreLogic._internal();
  final plat = MethodChannel("wasd");
  int steps = 0;
  int allsteps = 0;
  String lastDate=DateTime.now().toString().split(' ')[0];
  List<double> week = List.filled(7, 0.0);
  List<double> month = List.filled(12, 0.0);
  Function? _onUpdate;
  void init(Function onUpdate){
    _onUpdate = onUpdate;
    load().then((data){
      if(data.containsKey("steps")){
        steps = data["steps"];
        allsteps = data["allsteps"];
        lastDate = data["date"];
        if(data.containsKey("week")) week = List<double>.from(data["week"]);
        if(data.containsKey("month")) month = List<double>.from(data["month"]);
        _checkDate();
        printAll();
        _onUpdate?.call();
      }
    });
    plat.setMethodCallHandler((handler)async{
      if(handler.method =="onsss"){
        _checkDate();
        steps++;
        allsteps++;
        week.last++;
        month.last++;
        save();
        printAll();
        _onUpdate?.call();
      }
    });
  }
  Future<void> save() async{
    String js = jsonEncode({
      "steps":steps,
      "allsteps":allsteps,
      "date":lastDate,
      "week":week,
      "month":month,
    });
    await plat.invokeMethod("save",{"json":js});
  }
  Future<Map<String,dynamic>> load() async{
    String? js = await plat.invokeMethod("load","");
    if(js==null || js.isEmpty) return{};
    return jsonDecode(js);
  }
  void _checkDate(){
    String todayStr = DateTime.now().toString().split(' ')[0];
    if(lastDate == todayStr) return;
    DateTime last = DateTime.parse(lastDate);
    DateTime today = DateTime.parse(todayStr);
    int dayOff = today.difference(last).inDays;
    for(int i=0;i<dayOff;i++){
      week.removeAt(0);
      week.add(0);
    }
    int monOff = (today.year - last.year) * 12 + (today.month - last.month);
    for(int i=0;i<monOff;i++){
      month.removeAt(0);
      month.add(0);
    }
    steps = 0;
    lastDate = todayStr;
    save();
  }
  void printAll(){
    print(steps);
    print(allsteps);
    print(lastDate);
    print(week);
    print(month);
  }
}
class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final core = CoreLogic();
  final TextEditingController _controller = TextEditingController();
  @override
  void initState() {
    super.initState();
    core.init((){setState(() {});});
  }

  @override
  Widget build(BuildContext context) {
    double program = core.steps / 10000;
    return Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          title: Text(widget.title),
        ),
        body: ListView(children: [Column(mainAxisAlignment: MainAxisAlignment.center,children: [
          SizedBox(height: 20,),
          Stack(alignment: Alignment.center,children: [
            SizedBox(height: 200,width: 200,child: CircularProgressIndicator(value: program>1 ? 1: program,strokeWidth: 15,backgroundColor: Colors.grey,),),
            Column(mainAxisAlignment: MainAxisAlignment.center,children: [
              Text("${core.steps}",style: TextStyle(fontSize: 48,fontWeight: FontWeight.bold,color: Colors.black),),
              Text("步數",style: TextStyle(fontSize: 15,fontWeight: FontWeight.bold,color: Colors.black),),
              Text("目標：10,000步",style: TextStyle(fontSize: 18,fontWeight: FontWeight.bold,color: Colors.black),),
            ],)
          ],),
          SizedBox(height: 20,),
          Row(mainAxisAlignment: MainAxisAlignment.center,children: [
            Card(color: Colors.grey,child: Padding(padding: EdgeInsets.all(20),child: Column(mainAxisAlignment: MainAxisAlignment.center,children: [
              Text("今日行走距離",style: TextStyle(fontSize: 15,fontWeight: FontWeight.bold,color: Colors.black),),
              SizedBox(height: 10,),
              Text(core.steps/500 > 1 ?core.steps/500 > 10 ?core.steps/500 > 100 ? "${(core.steps / 500).toInt()} km" : "${(core.steps/500).toStringAsFixed(1)} km" :"${(core.steps/500).toStringAsFixed(2)} km" : "${(core.steps/2).toInt()} m",style: TextStyle(fontSize: 10,fontWeight: FontWeight.bold,color: Colors.black),),
            ],),),),
            Card(color: Colors.grey,child: Padding(padding: EdgeInsets.all(20),child: Column(mainAxisAlignment: MainAxisAlignment.center,children: [
              Text("今日消耗熱量",style: TextStyle(fontSize: 15,fontWeight: FontWeight.bold,color: Colors.black),),
              SizedBox(height: 10,),
              Text(core.steps*0.03 > 1 ?core.steps*0.03 > 10 ?core.steps*0.03 > 100 ? "${(core.steps *0.03).toInt()} kcal" : "${(core.steps*0.03).toStringAsFixed(1)} kcal" :"${(core.steps*0.03).toStringAsFixed(2)} kcal" : "${(core.steps*30)} cal",style: TextStyle(fontSize: 10,fontWeight: FontWeight.bold,color: Colors.black),),
            ],),),),
          ],),
          SizedBox(height: 20,),
          Padding(padding: EdgeInsets.all(20),child: Row(children: [
            Expanded(child: TextField(
              controller: _controller,
              maxLength: 10,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                  labelText: "設定當日時間",
                  border: OutlineInputBorder()
              ),
            )),
            ElevatedButton(onPressed: (){
              int? w = int.tryParse(_controller.text);
              if(w==null)return;
              core.allsteps += w - core.steps;
              core.month.last += w - core.steps;
              core.steps = w;
              core.week.last = w.toDouble();
              core._checkDate();
              core.printAll();
              core.save();
              _controller.clear();
              FocusScope.of(context).unfocus();
            }, child: Text("設定"))
          ],),),
          SizedBox(height: 20,),
          Row(mainAxisAlignment: MainAxisAlignment.center,children: [
            IconButton(onPressed: (){Navigator.push(context, MaterialPageRoute(builder: (builder)=>WP())).then((_)=>core.init((_){setState(() {});}));}, icon: Icon(Icons.bar_chart,size: 50,)),
            SizedBox(width: 10,),
            IconButton(onPressed: (){Navigator.push(context, MaterialPageRoute(builder: (builder)=>PP())).then((_)=>core.init((_){setState(() {});}));}, icon: Icon(Icons.emoji_events,size: 50,))
          ],)
        ],)],)
    );
  }
}
class WP extends StatefulWidget {
  const WP({super.key});

  @override
  State<WP> createState() => _WPState();
}

class _WPState extends State<WP> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final core = CoreLogic();
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this,duration: Duration(milliseconds: 1500));
    _controller.forward();
    core.init((){setState(() {});});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("數據介面"),leading: IconButton(onPressed: (){Navigator.pop(context);}, icon: Icon(Icons.arrow_back)),),
      body: ListView(),
    );
  }
}

class PP extends StatefulWidget {
  const PP({super.key});

  @override
  State<PP> createState() => _PPState();
}

class _PPState extends State<PP> {
  final core = CoreLogic();
  bool hahaha = true;
  bool hahaha2 = true;
  @override
  void initState() {
    super.initState();
    core.init((){setState(() {});});
  }
  @override
  Widget build(BuildContext context) {
    bool _inUnlock = core.steps > 10000;
    bool _inUnlock2 = core.steps > 1000000;
    return Scaffold(
      appBar: AppBar(title: Text("勳章介面"),leading: IconButton(onPressed: (){Navigator.pop(context);}, icon: Icon(Icons.arrow_back)),),
      body: ListView(children: [Column(mainAxisAlignment: MainAxisAlignment.center,children: [
        SizedBox(height: 20,),
        Text(_inUnlock ? "已解鎖(每日)" : "${core.steps}/10,000(每日)",style: TextStyle(fontWeight: FontWeight.bold,fontSize: 32,color: Colors.black),),
        SizedBox(height: 20,),
        ElevatedButton(onPressed: (){setState(() {hahaha=!hahaha;});}, child: Container(width: 220,height: 220,decoration: BoxDecoration(shape: BoxShape.circle,gradient: LinearGradient(colors: _inUnlock ? [Colors.amber,Colors.orangeAccent,Colors.yellow] : [Colors.grey,Colors.blueGrey,Colors.grey.shade400],begin: Alignment.topLeft,end: Alignment.bottomLeft),boxShadow: [BoxShadow(color: Colors.black45,blurRadius: 45,spreadRadius: 15)]),alignment: Alignment.center,child: Icon(_inUnlock ? Icons.emoji_events : Icons.lock, color: hahaha ? Colors.white : Colors.black,size: 100,),)),
        SizedBox(height: 20,),
        Text(_inUnlock ? "已解鎖(永久)" : "${core.allsteps}/1,000,000(永久)",style: TextStyle(fontWeight: FontWeight.bold,fontSize: 32,color: Colors.black),),
        SizedBox(height: 20,),
        ElevatedButton(onPressed: (){setState(() {hahaha2=!hahaha2;});}, child: Container(width: 220,height: 220,decoration: BoxDecoration(shape: BoxShape.circle,gradient: LinearGradient(colors: _inUnlock2 ? [Colors.amber,Colors.orangeAccent,Colors.yellow] : [Colors.grey,Colors.blueGrey,Colors.grey.shade400],begin: Alignment.topLeft,end: Alignment.bottomLeft),boxShadow: [BoxShadow(color: Colors.black45,blurRadius: 45,spreadRadius: 15)]),alignment: Alignment.center,child: Icon(_inUnlock2 ? Icons.emoji_events : Icons.lock, color: hahaha2 ? Colors.white : Colors.black,size: 100,),))
      ],)],),
    );
  }
}

