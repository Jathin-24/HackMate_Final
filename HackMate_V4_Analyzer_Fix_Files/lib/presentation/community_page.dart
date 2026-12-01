import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/community_repository.dart';

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});
  @override State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> with SingleTickerProviderStateMixin {
  late final CommunityRepository repo;
  late final TabController tabs;
  @override void initState() { super.initState(); repo = CommunityRepository(Supabase.instance.client); tabs = TabController(length: 6, vsync: this); }
  @override void dispose() { tabs.dispose(); super.dispose(); }
  void refresh() => setState(() {});
  Future<void> dialog(String title, List<Widget> fields, Future<void> Function() save) async {
    final formKey = GlobalKey<FormState>();
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(title: Text(title), content: Form(key: formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: fields))), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), FilledButton(onPressed: () async { if (formKey.currentState?.validate() != true) return; try { await save(); if (ctx.mounted) Navigator.pop(ctx); refresh(); } catch (e) { if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Could not save: $e'))); } }, child: const Text('Publish'))]));
  }
  TextEditingController c() => TextEditingController();
  String? requiredText(String? v) => v == null || v.trim().length < 3 ? 'Enter at least 3 characters' : null;
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('HackMate Community'), bottom: TabBar(controller: tabs, isScrollable: true, tabs: const [Tab(text: 'Community'), Tab(text: 'Projects'), Tab(text: 'Find teammates'), Tab(text: 'Portfolio'), Tab(text: 'My profile'), Tab(text: 'Spaces')])), body: TabBarView(controller: tabs, children: [_FeedTab(repo: repo, onCreate: _newPost), _ProjectsTab(repo: repo, onCreate: _newProject), _TeammatesTab(repo: repo, onCreate: _newRequest), _PortfolioTab(repo: repo, onCreate: _newAchievement), _CommunityProfileTab(repo: repo), _SpacesTab(repo:repo,onCreatePost:_newSpacePost,onCreateCollegeSpace:_newCollegeSpace)]));

  Future<void> _newSpacePost(String spaceId) async { final title=c(),body=c(); var type='discussion'; await dialog('Post in community space',[DropdownButtonFormField<String>(value:type,items:const [DropdownMenuItem(value:'discussion',child:Text('Discussion')),DropdownMenuItem(value:'question',child:Text('Question')),DropdownMenuItem(value:'experience',child:Text('Experience')),DropdownMenuItem(value:'technology',child:Text('Technology'))],onChanged:(v)=>type=v??type),TextFormField(controller:title,decoration:const InputDecoration(labelText:'Title'),validator:requiredText),TextFormField(controller:body,minLines:3,maxLines:6,decoration:const InputDecoration(labelText:'Message'),validator:requiredText)],()=>repo.createPost(type,title.text.trim(),body.text.trim(),spaceId:spaceId)); }
  Future<void> _newCollegeSpace() async { final college=c(); await dialog('Create college community',[TextFormField(controller:college,decoration:const InputDecoration(labelText:'College name'),validator:requiredText)],()=>repo.createCollegeSpace(college.text.trim())); }
  Future<void> _newPost() async { final title=c(), body=c(); var type='discussion'; await dialog('Create community post', [DropdownButtonFormField<String>(value:type, items: const [DropdownMenuItem(value:'discussion',child:Text('Discussion')),DropdownMenuItem(value:'question',child:Text('Question')),DropdownMenuItem(value:'experience',child:Text('Hackathon experience')),DropdownMenuItem(value:'technology',child:Text('Technology discussion')),DropdownMenuItem(value:'hackathon',child:Text('Hackathon topic'))], onChanged:(v)=>type=v??type), TextFormField(controller:title,decoration:const InputDecoration(labelText:'Title'),validator:requiredText),TextFormField(controller:body,minLines:4,maxLines:7,decoration:const InputDecoration(labelText:'Share details'),validator:requiredText)], () => repo.createPost(type,title.text.trim(),body.text.trim())); }
  Future<void> _newProject() async { final teams=await repo.myLeaderTeams(); final title=c(), body=c(), tech=c(), git=c(), demo=c(), slides=c(), images=c(), eventId=c(); String? teamId; await dialog('Publish project showcase', [DropdownButtonFormField<String?>(value:null,decoration:const InputDecoration(labelText:'Project ownership'),items:[const DropdownMenuItem<String?>(value:null,child:Text('Personal project')),...teams.map((t){final team=t['teams'] as Map;return DropdownMenuItem<String?>(value:t['team_id'].toString(),child:Text('Team · ${team['name']}'));})],onChanged:(v)=>teamId=v),TextFormField(controller:title,decoration:const InputDecoration(labelText:'Project title'),validator:requiredText),TextFormField(controller:body,minLines:3,maxLines:6,decoration:const InputDecoration(labelText:'Description'),validator:requiredText),TextFormField(controller:tech,decoration:const InputDecoration(labelText:'Technologies (comma separated)')),TextFormField(controller:git,decoration:const InputDecoration(labelText:'GitHub URL (https://)')),TextFormField(controller:demo,decoration:const InputDecoration(labelText:'Demo URL (https://)')),TextFormField(controller:slides,decoration:const InputDecoration(labelText:'Presentation URL (https://)')),TextFormField(controller:images,decoration:const InputDecoration(labelText:'Image URLs (comma separated, https://)')),TextFormField(controller:eventId,decoration:const InputDecoration(labelText:'Published hackathon ID (optional)'))], () => repo.createProject(title:title.text.trim(),description:body.text.trim(),technologies:tech.text.split(',').map((e)=>e.trim()).where((e)=>e.isNotEmpty).toList(),github:git.text.trim(),demo:demo.text.trim(),presentation:slides.text.trim(),images:images.text.split(',').map((e)=>e.trim()).where((e)=>e.isNotEmpty).toList(),teamId:teamId,eventId:eventId.text.trim())); }
  Future<void> _newRequest() async { final title=c(), body=c(), tech=c(), interests=c(), college=c(), eventId=c(); var availability='flexible'; await dialog('Find teammates', [TextFormField(controller:title,decoration:const InputDecoration(labelText:'What are you looking for?'),validator:requiredText),TextFormField(controller:body,minLines:3,maxLines:5,decoration:const InputDecoration(labelText:'Describe your idea and ideal teammate'),validator:requiredText),TextFormField(controller:tech,decoration:const InputDecoration(labelText:'Technologies (comma separated)')),TextFormField(controller:interests,decoration:const InputDecoration(labelText:'Interests (comma separated)')),TextFormField(controller:college,decoration:const InputDecoration(labelText:'College')),TextFormField(controller:eventId,decoration:const InputDecoration(labelText:'Published hackathon ID (optional)')),DropdownButtonFormField<String>(value:availability,decoration:const InputDecoration(labelText:'Availability'),items:const [DropdownMenuItem(value:'weekends',child:Text('Weekends')),DropdownMenuItem(value:'evenings',child:Text('Evenings')),DropdownMenuItem(value:'flexible',child:Text('Flexible')),DropdownMenuItem(value:'limited',child:Text('Limited'))],onChanged:(v)=>availability=v??availability)], () => repo.createTeammateRequest(title.text.trim(),body.text.trim(),tech.text.split(',').map((e)=>e.trim()).where((e)=>e.isNotEmpty).toList(),interests.text.split(',').map((e)=>e.trim()).where((e)=>e.isNotEmpty).toList(),availability,college.text.trim(),eventId:eventId.text.trim())); }
  Future<void> _newAchievement() async { final title=c(), issuer=c(), evidence=c(), eventId=c(); var type='participation'; await dialog('Add portfolio achievement', [DropdownButtonFormField<String>(value:type,items:const [DropdownMenuItem(value:'participation',child:Text('Participation')),DropdownMenuItem(value:'finalist',child:Text('Finalist')),DropdownMenuItem(value:'winner',child:Text('Winner')),DropdownMenuItem(value:'award',child:Text('Award')),DropdownMenuItem(value:'certificate',child:Text('Certificate'))],onChanged:(v)=>type=v??type),TextFormField(controller:title,decoration:const InputDecoration(labelText:'Achievement title'),validator:requiredText),TextFormField(controller:issuer,decoration:const InputDecoration(labelText:'Organizer / issuer')),TextFormField(controller:evidence,decoration:const InputDecoration(labelText:'Evidence URL (optional)')),TextFormField(controller:eventId,decoration:const InputDecoration(labelText:'Published hackathon ID (optional)'))], () => repo.addAchievement(type,title.text.trim(),issuer.text.trim(),evidence.text.trim(),eventId:eventId.text.trim())); }
}

class _FeedTab extends StatelessWidget { const _FeedTab({required this.repo,required this.onCreate}); final CommunityRepository repo; final VoidCallback onCreate;
 @override Widget build(BuildContext context)=>Column(children:[Padding(padding:const EdgeInsets.all(12),child:Row(children:[const Expanded(child:Text('Learn from builders, ask questions and share what you discover.')),FilledButton.icon(onPressed:onCreate,icon:const Icon(Icons.add),label:const Text('Post'))])),Expanded(child:FutureBuilder(future:repo.feed(),builder:(c,s){if(!s.hasData)return const Center(child:CircularProgressIndicator());final rows=s.data!;if(rows.isEmpty)return const Center(child:Text('No posts yet. Start a constructive conversation.'));return RefreshIndicator(onRefresh:()async{},child:ListView.builder(itemCount:rows.length,itemBuilder:(c,i){final p=rows[i];return Card(margin:const EdgeInsets.symmetric(horizontal:12,vertical:6),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Chip(label:Text(p['post_type'].toString())),const Spacer(),IconButton(tooltip:'Report post',onPressed:()=>_report(context,repo,'post',p['id'].toString()),icon:const Icon(Icons.flag_outlined))]),Text(p['title'].toString(),style:Theme.of(c).textTheme.titleMedium),const SizedBox(height:6),Text(p['body'].toString()),FutureBuilder(future:repo.comments(p['id'].toString()),builder:(cc,cs){if(!cs.hasData||cs.data!.isEmpty)return const SizedBox.shrink();return Padding(padding:const EdgeInsets.only(top:8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:cs.data!.take(3).map((cm)=>Padding(padding:const EdgeInsets.symmetric(vertical:3),child:Row(children:[Expanded(child:Text('↳ ${cm['body']}',style:Theme.of(cc).textTheme.bodySmall)),IconButton(tooltip:'Report comment',visualDensity:VisualDensity.compact,onPressed:()=>_report(context,repo,'comment',cm['id'].toString()),icon:const Icon(Icons.flag_outlined,size:16))]))).toList()));}),const SizedBox(height:8),Row(children:[Text(p['college']?.toString()??'HackMate community',style:Theme.of(c).textTheme.bodySmall),const Spacer(),TextButton.icon(onPressed:()=>_comment(context,repo,p['id'].toString()),icon:const Icon(Icons.chat_bubble_outline),label:const Text('Comment'))])])));}));}))]); }

class _ProjectsTab extends StatelessWidget {
  const _ProjectsTab({required this.repo, required this.onCreate});
  final CommunityRepository repo;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        const Expanded(child: Text('Discover projects, demos and work shared by teams.')),
        FilledButton.icon(onPressed: onCreate, icon: const Icon(Icons.add), label: const Text('Showcase')),
      ]),
    ),
    Expanded(
      child: FutureBuilder<List<List<Map<String, dynamic>>>>(
        future: Future.wait([repo.projects(), repo.directory()]),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Projects unavailable: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final projects = snapshot.data![0];
          final people = {for (final p in snapshot.data![1]) p['user_id'].toString(): p};
          if (projects.isEmpty) return const Center(child: Text('No public projects yet.'));
          return ListView(children: projects.map((project) => _ProjectCard(
            project: project,
            people: people,
            onReport: () => _report(context, repo, 'project', project['id'].toString()),
          )).toList());
        },
      ),
    ),
  ]);
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, required this.people, required this.onReport});
  final Map<String, dynamic> project;
  final Map<String, dynamic> people;
  final VoidCallback onReport;

  Future<void> open(String? value) async {
    final uri = Uri.tryParse(value ?? '');
    if (uri != null && uri.scheme == 'https') await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final images = project['image_urls'] as List? ?? [];
    final members = project['project_showcase_members'] as List? ?? [];
    final memberNames = members.map((m) {
      final profile = people[m['user_id']?.toString()];
      final name = profile?['display_name']?.toString();
      return name == null || name.trim().isEmpty ? 'Private contributor' : name;
    }).toSet().toList();
    return Card(
      margin: const EdgeInsets.all(10),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (images.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(images.first.toString(), height: 160, width: double.infinity, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ),
          Row(children: [
            Expanded(child: Text(project['title'].toString(), style: Theme.of(context).textTheme.titleMedium)),
            IconButton(tooltip: 'Report project', onPressed: onReport, icon: const Icon(Icons.flag_outlined)),
          ]),
          Text(project['description'].toString()),
          if (memberNames.isNotEmpty) Text('Contributors · ${memberNames.join(', ')}', style: Theme.of(context).textTheme.bodySmall),
          Wrap(spacing: 5, children: [
            ...(project['technologies'] as List? ?? []).map((x) => Chip(label: Text(x.toString()))),
          ]),
          Wrap(spacing: 6, children: [
            if (project['github_url'] != null) TextButton.icon(onPressed: () => open(project['github_url']?.toString()), icon: const Icon(Icons.code), label: const Text('GitHub')),
            if (project['demo_url'] != null) TextButton.icon(onPressed: () => open(project['demo_url']?.toString()), icon: const Icon(Icons.play_circle_outline), label: const Text('Demo')),
            if (project['presentation_url'] != null) TextButton.icon(onPressed: () => open(project['presentation_url']?.toString()), icon: const Icon(Icons.slideshow_outlined), label: const Text('Presentation')),
          ]),
        ]),
      ),
    );
  }
}

class _TeammatesTab extends StatelessWidget {
  const _TeammatesTab({required this.repo, required this.onCreate});
  final CommunityRepository repo;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        const Expanded(child: Text('Connect through opt-in teammate requests. Your email stays private.')),
        FilledButton.icon(onPressed: onCreate, icon: const Icon(Icons.person_add_alt), label: const Text('Request')),
      ]),
    ),
    _IncomingInvitationsPanel(repo: repo),
    Expanded(
      child: FutureBuilder<List<List<Map<String, dynamic>>>>(
        future: Future.wait([repo.teammateRequests(), repo.directory()]),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Teammates unavailable: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final requests = snapshot.data![0];
          final people = {for (final p in snapshot.data![1]) p['user_id'].toString(): p};
          if (requests.isEmpty) return const Center(child: Text('No open teammate requests right now.'));
          return ListView(
            children: requests.map<Widget>((request) {
              final person = people[request['owner_user_id'].toString()];
              final displayName = person == null || (person['display_name']?.toString().trim().isEmpty ?? true)
                  ? 'HackMate student'
                  : person['display_name'].toString();
              return Card(
                margin: const EdgeInsets.all(10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    InkWell(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PublicStudentPortfolioPage(userId: request['owner_user_id'].toString()))),
                      child: Text(displayName, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.primary)),
                    ),
                    Text(request['title'].toString(), style: Theme.of(context).textTheme.titleMedium),
                    Text(person?['college']?.toString() ?? request['college']?.toString() ?? ''),
                    Text(request['description'].toString()),
                    if ((request['organizer_event_id']?.toString() ?? '').isNotEmpty) Text('Hackathon · ${request['organizer_event_id']}', style: Theme.of(context).textTheme.bodySmall),
                    Wrap(spacing: 5, children: [
                      ...(request['technologies'] as List? ?? []).map((x) => Chip(label: Text(x.toString()))),
                      ...(person?['interests'] as List? ?? []).take(3).map((x) => Chip(label: Text(x.toString()))),
                      Chip(label: Text(request['availability'].toString())),
                    ]),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Wrap(spacing: 4, children: [
                        FilledButton.tonal(
                          onPressed: () => _invite(context, repo, request['owner_user_id'].toString(), request['id'].toString()),
                          child: const Text('Request to collaborate'),
                        ),
                        TextButton(
                          onPressed: () async {
                            try {
                              await repo.block(request['owner_user_id'].toString());
                              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Student blocked.')));
                            } catch (e) {
                              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not block: $e')));
                            }
                          },
                          child: const Text('Block'),
                        ),
                      ]),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                        tooltip: 'Report request',
                        onPressed: () => _report(context, repo, 'teammate_request', request['id'].toString()),
                        icon: const Icon(Icons.flag_outlined),
                      ),
                    ),
                  ]),
                ),
              );
            }).toList(),
          );
        },
      ),
    ),
  ]);
}

class _PortfolioTab extends StatelessWidget { const _PortfolioTab({required this.repo,required this.onCreate}); final CommunityRepository repo; final VoidCallback onCreate;
 @override Widget build(BuildContext context)=>Column(children:[Padding(padding:const EdgeInsets.all(12),child:Row(children:[const Expanded(child:Text('Build a record of your hackathon journey. Self-reported and verified achievements are distinguished.')),FilledButton.icon(onPressed:onCreate,icon:const Icon(Icons.add),label:const Text('Add'))])),Expanded(child:FutureBuilder(future:Future.wait([repo.myAchievements(),repo.portfolioOverview(),repo.myBadges()]),builder:(c,s){if(s.hasError)return Center(child:Text('Portfolio unavailable: ${s.error}'));if(!s.hasData)return const Center(child:CircularProgressIndicator());final achievements=s.data![0] as List<Map<String,dynamic>>;final overview=s.data![1] as Map<String,List<Map<String,dynamic>>>;final badges=s.data![2] as List<Map<String,dynamic>>;return ListView(padding:const EdgeInsets.all(12),children:[Text('Your hackathon journey',style:Theme.of(c).textTheme.titleMedium),Wrap(spacing:8,children:[_PortfolioMetric(label:'Hackathons',value:'${overview['hackathons']!.length}'),_PortfolioMetric(label:'Projects',value:'${overview['projects']!.length}'),_PortfolioMetric(label:'Teams',value:'${overview['teams']!.length}')]),const SizedBox(height:12),Text('Achievements',style:Theme.of(c).textTheme.titleMedium),if(achievements.isEmpty)const Text('No achievements yet. Add your first milestone.'),...achievements.map((a)=>Card(child:ListTile(leading:Icon(a['verification_status']=='verified'?Icons.verified:Icons.pending_outlined,color:a['verification_status']=='verified'?Colors.green:null),title:Text(a['title'].toString()),subtitle:Text('${a['achievement_type']} · ${a['verification_status']=='verified'?'Organizer verified':a['verification_status']=='pending'?'Awaiting verification':a['verification_status']=='rejected'?'Not verified':'Self-reported'}')))),const SizedBox(height:12),Text('Projects',style:Theme.of(c).textTheme.titleMedium),...overview['projects']!.map((p)=>ListTile(leading:const Icon(Icons.code),title:Text(p['title'].toString()),subtitle:Text((p['technologies'] as List? ?? []).join(' · ')))),Text('Hackathons',style:Theme.of(c).textTheme.titleMedium),...overview['hackathons']!.map((h)=>ListTile(leading:const Icon(Icons.emoji_events_outlined),title:Text(h['name'].toString()),subtitle:Text(h['status'].toString()))),Text('Team collaborations',style:Theme.of(c).textTheme.titleMedium),...overview['teams']!.map((t)=>ListTile(leading:const Icon(Icons.groups_outlined),title:Text((t['teams'] as Map?)?['name']?.toString()??'Team'),subtitle:Text(t['member_role'].toString()))),const SizedBox(height:12),Text('Optional badges',style:Theme.of(c).textTheme.titleMedium),...badges.map((b){final info=b['community_badges'] as Map? ?? {};return StatefulBuilder(builder:(badgeContext,badgeSetState)=>SwitchListTile(value:b['opted_in']==true,title:Text(info['name']?.toString()??b['badge_id'].toString()),subtitle:Text(info['description']?.toString()??''),onChanged:(v)async{try{await repo.toggleBadge(b['badge_id'].toString(),v);badgeSetState(()=>b['opted_in']=v);}catch(e){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text('Could not update badge: $e')));}}));}) ]);}))]); }

class _CommunityProfileTab extends StatefulWidget { const _CommunityProfileTab({required this.repo}); final CommunityRepository repo; @override State<_CommunityProfileTab> createState()=>_CommunityProfileTabState(); }
class _CommunityProfileTabState extends State<_CommunityProfileTab> { final name=TextEditingController(),college=TextEditingController(),bio=TextEditingController(),tech=TextEditingController(),interest=TextEditingController(); bool discoverable=false,contact=true,loading=true; String availability='flexible';
 @override void initState(){super.initState();widget.repo.myCommunityProfile().then((p){if(!mounted)return;if(p!=null){name.text=p['display_name']??'';college.text=p['college']??'';bio.text=p['bio']??'';tech.text=((p['technologies'] as List?)??[]).join(', ');interest.text=((p['interests'] as List?)??[]).join(', ');discoverable=p['discoverable']==true;contact=p['contact_requests_enabled']!=false;availability=p['availability']??'flexible';}setState(()=>loading=false);});}
 @override void dispose(){name.dispose();college.dispose();bio.dispose();tech.dispose();interest.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>loading?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(18),children:[Text('Your community profile',style:Theme.of(context).textTheme.titleLarge),const Text('This profile is separate from your private account information.'),TextField(controller:name,decoration:const InputDecoration(labelText:'Display name')),TextField(controller:college,decoration:const InputDecoration(labelText:'College')),TextField(controller:bio,minLines:2,maxLines:4,decoration:const InputDecoration(labelText:'About you')),TextField(controller:tech,decoration:const InputDecoration(labelText:'Technologies (comma separated)')),TextField(controller:interest,decoration:const InputDecoration(labelText:'Interests (comma separated)')),DropdownButtonFormField<String>(value:availability,decoration:const InputDecoration(labelText:'Availability'),items:const [DropdownMenuItem(value:'weekends',child:Text('Weekends')),DropdownMenuItem(value:'evenings',child:Text('Evenings')),DropdownMenuItem(value:'flexible',child:Text('Flexible')),DropdownMenuItem(value:'limited',child:Text('Limited')),DropdownMenuItem(value:'not_available',child:Text('Not available'))],onChanged:(v)=>setState(()=>availability=v??availability)),SwitchListTile(contentPadding:EdgeInsets.zero,value:discoverable,onChanged:(v)=>setState(()=>discoverable=v),title:const Text('Show me in teammate discovery')),SwitchListTile(contentPadding:EdgeInsets.zero,value:contact,onChanged:(v)=>setState(()=>contact=v),title:const Text('Accept collaboration requests')),FilledButton(onPressed:()async{try{await widget.repo.saveCommunityProfile(name:name.text.trim(),college:college.text.trim(),bio:bio.text.trim(),technologies:tech.text.split(',').map((e)=>e.trim()).where((e)=>e.isNotEmpty).toList(),interests:interest.text.split(',').map((e)=>e.trim()).where((e)=>e.isNotEmpty).toList(),availability:availability,discoverable:discoverable,contactRequests:contact);if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Community profile saved.')));}catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Save failed: $e')));}},child:const Text('Save profile'))]); }

class PublicStudentPortfolioPage extends StatelessWidget { const PublicStudentPortfolioPage({super.key,required this.userId}); final String userId; @override Widget build(BuildContext context){final repo=CommunityRepository(Supabase.instance.client);return Scaffold(appBar:AppBar(title:const Text('Student portfolio')),body:FutureBuilder(future:Future.wait([repo.publicProfile(userId),repo.publicProjects(userId),repo.verifiedAchievements(userId)]),builder:(c,s){if(s.hasError)return const Center(child:Text('Portfolio is unavailable.'));if(!s.hasData)return const Center(child:CircularProgressIndicator());final profile=s.data![0] as Map<String,dynamic>?;if(profile==null)return const Center(child:Text('This student profile is not public.'));final projects=s.data![1] as List<Map<String,dynamic>>;final achievements=s.data![2] as List<Map<String,dynamic>>;return ListView(padding:const EdgeInsets.all(18),children:[Row(children:[Expanded(child:Text(profile['display_name']?.toString()??'Student',style:Theme.of(c).textTheme.headlineSmall)),IconButton(tooltip:'Report profile',onPressed:()=>_report(context,repo,'profile',userId),icon:const Icon(Icons.flag_outlined))]),Text(profile['college']?.toString()??''),const SizedBox(height:8),Text(profile['bio']?.toString()??''),Wrap(spacing:6,children:[...(profile['technologies'] as List? ?? []).map((v)=>Chip(label:Text(v.toString())))]),const SizedBox(height:16),Text('Public projects',style:Theme.of(c).textTheme.titleLarge),if(projects.isEmpty)const Text('No public projects yet.'),...projects.map((p)=>Card(child:ListTile(title:Text(p['title'].toString()),subtitle:Text('${p['description']}\n${(p['technologies'] as List? ?? []).join(' · ')}')))),const SizedBox(height:16),Text('Verified achievements',style:Theme.of(c).textTheme.titleLarge),if(achievements.isEmpty)const Text('No verified achievements yet.'),...achievements.map((a)=>ListTile(leading:const Icon(Icons.verified,color:Colors.green),title:Text(a['title'].toString()),subtitle:Text('${a['achievement_type']} · ${a['issuer']??'Verified'}')))]);}) );} }

class _SpacesTab extends StatelessWidget { const _SpacesTab({required this.repo,required this.onCreatePost,required this.onCreateCollegeSpace}); final CommunityRepository repo; final ValueChanged<String> onCreatePost; final VoidCallback onCreateCollegeSpace; @override Widget build(BuildContext context)=>Column(children:[Padding(padding:const EdgeInsets.all(12),child:Row(children:[const Expanded(child:Text('College communities and event-specific discussion spaces.')),FilledButton.tonal(onPressed:onCreateCollegeSpace,child:const Text('Create college space'))])),Expanded(child:FutureBuilder(future:repo.spaces(),builder:(c,s){if(s.hasError)return Center(child:Text('Spaces unavailable: ${s.error}'));if(!s.hasData)return const Center(child:CircularProgressIndicator());if(s.data!.isEmpty)return const Center(child:Text('No community spaces yet.'));return ListView(children:s.data!.map((space)=>Card(child:ListTile(leading:Icon(space['space_type']=='college'?Icons.school_outlined:Icons.emoji_events_outlined),title:Text(space['name'].toString()),subtitle:Text(space['space_type']=='college'?'College community':'Hackathon discussion'),trailing:FilledButton.tonal(onPressed:()=>onCreatePost(space['id'].toString()),child:const Text('Discuss'))))).toList());}))]); }

class _IncomingInvitationsPanel extends StatefulWidget { const _IncomingInvitationsPanel({required this.repo}); final CommunityRepository repo; @override State<_IncomingInvitationsPanel> createState()=>_IncomingInvitationsPanelState(); }
class _IncomingInvitationsPanelState extends State<_IncomingInvitationsPanel> { @override Widget build(BuildContext context)=>FutureBuilder(future:widget.repo.incomingInvitations(),builder:(c,s){if(!s.hasData||s.data!.isEmpty)return const SizedBox.shrink();return Card(margin:const EdgeInsets.fromLTRB(12,0,12,8),child:Padding(padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Collaboration invitations',style:TextStyle(fontWeight:FontWeight.bold)),...s.data!.map((i)=>ListTile(title:Text(i['message'].toString()),trailing:Wrap(children:[IconButton(tooltip:'Accept',onPressed:()async{await widget.repo.respond(i['id'].toString(),true);if(mounted)setState((){});},icon:const Icon(Icons.check,color:Colors.green)),IconButton(tooltip:'Decline',onPressed:()async{await widget.repo.respond(i['id'].toString(),false);if(mounted)setState((){});},icon:const Icon(Icons.close))])))])));}); }
class _PortfolioMetric extends StatelessWidget { const _PortfolioMetric({required this.label,required this.value}); final String label,value; @override Widget build(BuildContext context)=>Chip(avatar:const Icon(Icons.insights_outlined,size:18),label:Text('$label · $value')); }

Future<void> _comment(BuildContext context,CommunityRepository repo,String postId) async { final controller=TextEditingController(); await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Add a comment'),content:TextField(controller:controller,minLines:2,maxLines:5,decoration:const InputDecoration(labelText:'Your response')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{try{await repo.comment(postId,controller.text.trim());if(ctx.mounted)Navigator.pop(ctx);if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Comment added.')));}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text('Could not comment: $e')));}},child:const Text('Comment'))])); }

Future<void> _invite(BuildContext context,CommunityRepository repo,String userId,String requestId) async { final controller=TextEditingController(text:'Hi! I saw your teammate request and would like to discuss collaborating.'); await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Send collaboration request'),content:TextField(controller:controller,minLines:2,maxLines:4,decoration:const InputDecoration(labelText:'Message')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{try{await repo.invite(userId,controller.text.trim(),requestId:requestId);if(ctx.mounted)Navigator.pop(ctx);if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Request sent.')));}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text('Could not send: $e')));}},child:const Text('Send'))])); }
Future<void> _report(BuildContext context,CommunityRepository repo,String type,String id) async {var reason='spam';final details=TextEditingController();await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Report content'),content:Column(mainAxisSize:MainAxisSize.min,children:[DropdownButtonFormField<String>(value:reason,items:const [DropdownMenuItem(value:'spam',child:Text('Spam')),DropdownMenuItem(value:'harassment',child:Text('Harassment')),DropdownMenuItem(value:'misinformation',child:Text('Misinformation')),DropdownMenuItem(value:'copyright',child:Text('Copyright')),DropdownMenuItem(value:'inappropriate',child:Text('Inappropriate')),DropdownMenuItem(value:'other',child:Text('Other'))],onChanged:(v)=>reason=v??reason),TextField(controller:details,decoration:const InputDecoration(labelText:'Additional details'))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{try{await repo.report(type,id,reason,details.text);if(ctx.mounted)Navigator.pop(ctx);}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text('Report failed: $e')));}},child:const Text('Submit report'))]));}
