part of 'gym_app.dart';

class MemberStart extends HookWidget {
  const MemberStart({super.key});
  @override
  Widget build(BuildContext context) {
    final page = useState('splash'),
        busy = useState(false),
        message = useState('');
    final phone = useTextEditingController(text: '+91 '),
        otp = useTextEditingController(),
        email = useTextEditingController(),
        password = useTextEditingController();
    final create = useState(false),
        demo = useRef(false),
        model = useState<MemberPortal?>(null),
        step = useState(0), enrollmentVersion=useState(0);
    Future<void> open(bool sample, [String previewRole = 'member']) async {
      if (busy.value) return;
      busy.value = true;
      message.value = '';
      try {
        final m = MemberPortal(sample);
        await m.open();
        if(sample) m.role=previewRole;
        if (context.mounted) {
          model.value = m;
          demo.value = sample;
          page.value =
              m.data['profileSet'] == true ||
                  (!sample && m.data['name'] != 'Member')
              ? 'member'
              : 'goals';
        }
      } catch (e) {
        if (context.mounted) message.value = cleanError(e);
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    useEffect(() {
      var valid = true;
      StreamSubscription<dynamic>? auth;
      Future<void> boot() async {
        await Future<void>.delayed(const Duration(milliseconds: 450));
        if (!valid) return;
        try {
          await restoreEnrollment();
          if(!valid)return;
          page.value = enrollmentVersion.value==0?'intro':'login';
          if (liveGymConfigured) {
            await initGymIdentity();
            if (!valid) return;
            auth = sb.Supabase.instance.client.auth.onAuthStateChange.listen((
              event,
            ) {
              if (valid &&
                  event.session != null &&
                  model.value == null &&
                  !busy.value)
                unawaited(open(false));
            });
          }
        } catch (e) {
          if (valid) {page.value='login';message.value = cleanError(e);}
        }
      }

      boot();
      return () {
        valid = false;
        auth?.cancel();
      };
    }, [enrollmentVersion.value]);
    Future<void> work(Future<void> Function() fn) async {
      if (busy.value) return;
      busy.value = true;
      message.value = '';
      try {
        await fn();
      } catch (e) {
        if (context.mounted) message.value = cleanError(e);
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    Future<void> authWork(
      Future<void> Function(sb.GoTrueClient auth) fn,
    ) async {
      await work(() async {
        if (!liveGymConfigured)
          throw const FormatException(
            'Choose Connect your gym and enter the invitation link, or explore the sample gym.',
          );
        await initGymIdentity();
        await fn(sb.Supabase.instance.client.auth);
      });
      if (gymIdentityInitialized &&
          context.mounted &&
          model.value == null &&
          sb.Supabase.instance.client.auth.currentSession != null)
        await open(false);
    }

    Future<void> enrollment() async {
      if(liveGymConfigured){
        final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text('Disconnect $joinedName?'),actions:[
          TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
          FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Disconnect'))]));
        if(yes==true)await work(() async {await forgetEnrollment();if(context.mounted)enrollmentVersion.value++;});
        return;
      }
      String invite='';
      final input=await showDialog<String>(context:context,builder:(c)=>AlertDialog(title:const Text('Connect your gym'),
        content:TextField(autocorrect:false,keyboardType:TextInputType.url,onChanged:(v)=>invite=v,decoration:const InputDecoration(labelText:'Gym invitation link',hintText:'https://…/join/…')),
        actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,invite),child:const Text('Find gym'))]));
      if(input==null||!context.mounted)return;
      await work(() async {
        final info=await resolveGymInvite(input);if(!context.mounted)return;
        final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text("Connect to ${info['name']}?"),
          content:Text("Gym server: ${info['server']}\nSign-in service: ${info['identity']}"),actions:[
          TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
          FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Connect'))]));
        if(yes!=true)return;
        await saveEnrollment(info);if(context.mounted)enrollmentVersion.value++;
      });
    }
    Future<void> logout() async {
      await model.value?.logout();
      if (context.mounted) {
        model.value = null;
        page.value = 'login';
      }
    }

    if (model.value != null) {
      final m=model.value!;
      return ListenableBuilder(listenable:m,builder:(_,__) {
        if(m.role!='member') return TeamWorkspace(m,key:ValueKey(m.role),onLogout:logout);
        if(page.value=='goals') return MemberPage(m, section:'goals',onContinue:() async {if(context.mounted)page.value='member';},onLogout:logout);
        return MemberPage(m,onLogout:logout);
      });
    }
    Future<void> preview() async {
      final role = await Navigator.push<String>(context,MaterialPageRoute(builder:(_)=>const SampleRolePicker()));
      if(context.mounted && role!=null)await open(true,role);
    }
    void owner() => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const GymEntry()),
    );
    final intro = page.value == 'intro';
    Widget cta(String s, VoidCallback fn) =>
        FilledButton(onPressed: busy.value ? null : fn, child: Text(s));
    if (page.value == 'splash')
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _Monogram(),
              gap(),
              Text(
                const String.fromEnvironment(
                  'GYM_NAME',
                  defaultValue: 'Ultimate Fitness',
                ),
                style: editorial(40),
              ),
              Text(
                'P R E M I U M   F I T N E S S   C L U B',
                style: detail(10),
              ),
              gap(18),
              const SizedBox(
                width: 90,
                child: LinearProgressIndicator(color: gold),
              ),
            ],
          ),
        ),
      );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
              children: [
                if (intro) ...[
                  Text(gymDisplayName,style:editorial(24)),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => page.value = 'login',
                      child: const Text('Sign in'),
                    ),
                  ),
                  heroPanel(
                    Center(
                      child: SizedBox.square(
                        dimension: 146,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            const SizedBox.expand(
                              child: CircularProgressIndicator(
                                value: .72,
                                color: gold,
                                backgroundColor: sand,
                                strokeWidth: 10,
                              ),
                            ),
                            Text('72%', style: editorial(32)),
                          ],
                        ),
                      ),
                    ),
                    height: 222,
                  ),
                  gap(24),
                  Text(
                    [
                      'Track every rep,\nsee real progress',
                      'Book a class that fits your day',
                      'Your gym, ready to talk',
                    ][step.value],
                    style: editorial(34),
                  ),
                  gap(10),
                  Text(
                    [
                      'Personal workout plans, live class booking and progress analytics — all in one app.',
                      'Reserve a class, join the waitlist or book time with a trainer.',
                      'Ask the voice assistant about your activity in Malayalam or English.',
                    ][step.value],
                    style: detail(16),
                  ),
                  gap(24),
                  Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Container(
                          width: i == step.value ? 24 : 7,
                          height: 6,
                          margin: const EdgeInsets.only(right: 4),
                          decoration: BoxDecoration(
                            color: i == step.value ? gold : sand,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                    ],
                  ),
                  gap(22),
                  cta('Next', () {
                    if (step.value == 2) {
                      page.value = 'login';
                    } else {
                      step.value++;
                    }
                  }),
                ] else ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: BackButton(
                      onPressed: () {
                        page.value = page.value == 'login' ? 'intro' : 'login';
                        message.value = '';
                      },
                    ),
                  ),
                  gap(16),
                  Text(switch (page.value) {
                    'otp' => 'Verify your number',
                    'email' =>
                      create.value ? 'Create your account' : 'Email sign-in',
                    _ => 'Welcome back 👋',
                  }, style: editorial(32)),
                  gap(8),
                  Text(
                    page.value == 'otp'
                        ? 'Enter the six-digit code sent to ${phone.text}.'
                        : 'Log in to continue your fitness journey.',
                    style: detail(),
                  ),
                  gap(20),
                  if (page.value == 'login') ...[
                    TextField(
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Mobile number',
                      ),
                    ),
                    gap(12),
                    cta(
                      'Send OTP',
                      () => authWork((auth) async {
                        await auth.signInWithOtp(
                          phone: phone.text.replaceAll(' ', ''),
                        );
                        if (context.mounted) page.value = 'otp';
                      }),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        'or continue with',
                        textAlign: TextAlign.center,
                        style: detail(12),
                      ),
                    ),
                    for (final pair in [
                      ('Google', sb.OAuthProvider.google),
                      ('Apple', sb.OAuthProvider.apple),
                    ])
                      OutlinedButton(
                        onPressed: busy.value
                            ? null
                            : () => authWork((auth) async {
                                await auth.signInWithOAuth(
                                  pair.$2,
                                  redirectTo: kIsWeb
                                      ? Uri.base.origin
                                      : "${const String.fromEnvironment('GYM_AUTH_SCHEME', defaultValue: 'com.bilvok.gym')}://login-callback",
                                );
                              }),
                        child: Text('Continue with ${pair.$1}'),
                      ),
                    OutlinedButton(
                      onPressed: () {
                        page.value = 'email';
                        message.value = '';
                      },
                      child: const Text('Use Email & Password'),
                    ),
                  ] else if (page.value == 'otp') ...[
                    TextField(
                      controller: otp,
                      maxLength: 6,
                      keyboardType: TextInputType.number,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      decoration: const InputDecoration(
                        labelText: 'Verification code',
                      ),
                    ),
                    cta(
                      'Verify & Continue',
                      () => authWork((auth) async {
                        await auth.verifyOTP(
                          type: sb.OtpType.sms,
                          phone: phone.text.replaceAll(' ', ''),
                          token: otp.text.trim(),
                        );
                      }),
                    ),
                    TextButton(
                      onPressed: busy.value
                          ? null
                          : () => authWork(
                              (auth) => auth.signInWithOtp(
                                phone: phone.text.replaceAll(' ', ''),
                              ),
                            ),
                      child: const Text('Resend code'),
                    ),
                  ] else ...[
                    TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                    gap(8),
                    TextField(
                      controller: password,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Password'),
                    ),
                    gap(12),
                    cta(
                      create.value ? 'Create account' : 'Sign in',
                      () => authWork((auth) async {
                        if (create.value) {
                          final response = await auth.signUp(
                            email: email.text.trim(),
                            password: password.text,
                          );
                          if (response.session == null && context.mounted)
                            message.value =
                                'Check your email to confirm your account.';
                        } else {
                          await auth.signInWithPassword(
                            email: email.text.trim(),
                            password: password.text,
                          );
                        }
                      }),
                    ),
                    TextButton(
                      onPressed: () => create.value = !create.value,
                      child: Text(
                        create.value
                            ? 'Already registered? Sign in'
                            : 'Create an account',
                      ),
                    ),
                  ],
                ],
                gap(8),
                OutlinedButton.icon(
                  onPressed: busy.value ? null : preview,
                  icon: const Icon(Icons.fitness_center),
                  label: const Text('Explore sample gym'),
                ),
                if(!fixedGymBuild) TextButton.icon(onPressed:busy.value?null:enrollment,icon:const Icon(Icons.link),
                  label:Text(liveGymConfigured?'Disconnect $joinedName':'Connect your gym')),
                TextButton(
                  onPressed: busy.value ? null : owner,
                  child: const Text('Owner setup'),
                ),
                if (busy.value) const LinearProgressIndicator(color: gold),
                if (message.value.isNotEmpty)
                  Text(message.value, style: detail(13)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Monogram extends StatelessWidget {
  const _Monogram();
  @override
  Widget build(BuildContext context) => Container(
    width: 80,
    height: 80,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: gold,
      borderRadius: BorderRadius.circular(22),
    ),
    child: const Text(
      String.fromEnvironment('GYM_MONOGRAM', defaultValue: 'UF'),
      style: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        color: wine,
      ),
    ),
  );
}
