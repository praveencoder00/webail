
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:mailmind/services/ai_services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'package:mailmind/app_state.dart';
import 'package:mailmind/app_theme.dart';
import 'package:mailmind/common.dart';
import 'package:mailmind/models.dart';
import 'package:mailmind/voice_sphere.dart';


class OverviewScreen extends StatefulWidget {
  const OverviewScreen({super.key});

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  static const _steps = [
    'Sending request',
    'AI response ready',
    'Speaking response',
  ];

  static const _prompts = [
    'What are my priority emails?',
    'Which emails need a reply today?',
    'Find a time for a meeting tomorrow',
    'Draft a reply to the latest email',
  ];

  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();

  late final Future<void> _ttsReady;

  bool _speechReady = false;
  String _recognizedText = '';

  VoiceMode mode = VoiceMode.idle;

  String status = 'Tap the sphere to talk';
  String transcript = 'Say hello to MailMind!';

  int step = -1;

  @override
  void initState() {
    super.initState();
    _ttsReady = _initializeTts();
  }

  Future<void> _initializeTts() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.48);
    await _tts.setVolume(1.0);
    await _tts.awaitSpeakCompletion(true);
  }

  Future<void> _initializeSpeech() async {
    if (_speechReady) return;

    _speechReady = await _speech.initialize(
      onStatus: (speechStatus) {
        if (!mounted || mode != VoiceMode.listening) return;

        if (speechStatus == 'done' ||
            speechStatus == 'notListening') {
          setState(() {
            status = 'Tap the sphere to send your message';
          });
        }
      },
      onError: (error) {
        if (!mounted) return;

        setState(() {
          mode = VoiceMode.idle;
          status = 'Speech recognition error';
          step = -1;
        });

        toast(context, 'Could not recognize speech. Please try again.');
      },
    );
  }

  Future<void> _startListening() async {
    if (appState.paused) {
      toast(context, 'Agent is paused');
      return;
    }

    setState(() {
      mode = VoiceMode.listening;
      status = 'Initializing microphone...';
      transcript = 'Waiting for your voice...';
      step = -1;
      _recognizedText = '';
    });

    try {
      await _initializeSpeech();

      if (!mounted) return;

      if (!_speechReady) {
        throw Exception(
          'Speech recognition is unavailable in this browser.',
        );
      }

      setState(() {
        status = 'Listening...';
      });

      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;

          setState(() {
            _recognizedText = result.recognizedWords;

            transcript = _recognizedText.isEmpty
                ? 'Listening...'
                : '“$_recognizedText”';
          });
        },
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        mode = VoiceMode.idle;
        status = 'Could not start microphone';
        transcript = error.toString();
      });
    }
  }

  Future<void> _stopListeningAndAsk() async {
    try {
      await _speech.stop();
    } catch (_) {}

    if (!mounted) return;

    final question = _recognizedText.trim();

    if (question.isEmpty) {
      setState(() {
        mode = VoiceMode.idle;
        status = 'No speech detected';
        transcript = 'Tap the sphere and try again.';
      });
      return;
    }

    await _ask(question);
  }

  Future<void> _tapSphere() async {
    if (appState.paused) {
      toast(context, 'Agent is paused');
      return;
    }

    if (mode == VoiceMode.idle) {
      await _startListening();
      return;
    }

    if (mode == VoiceMode.listening) {
      await _stopListeningAndAsk();
    }
  }

  Future<void> _ask(String question) async {
    if (appState.paused) {
      toast(context, 'Agent is paused');
      return;
    }

    if (mode == VoiceMode.thinking ||
        mode == VoiceMode.speaking) {
      return;
    }

    // Stop any previous speech output.
    await _tts.stop();

    setState(() {
      mode = VoiceMode.thinking;
      status = 'Connecting to MailMind...';
      transcript = 'You: "$question"';
      step = 0;
    });

    try {
      // Send the user's question to FastAPI and Groq.
      final answer = await AIService.sendMessage(question);

      if (!mounted) return;

      setState(() {
        step = 1;
        status = 'Preparing response...';
        transcript = 'You: "$question"\n\nMailMind: $answer';
      });

      // Speak the actual AI-generated response.
      await _ttsReady;

      if (!mounted) return;

      setState(() {
        mode = VoiceMode.speaking;
        status = 'Speaking...';
        step = 2;
      });

      await _tts.speak(answer);

      if (!mounted) return;

      setState(() {
        mode = VoiceMode.idle;
        status = 'Tap the sphere to talk';
        step = -1;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        mode = VoiceMode.idle;
        status = 'Something went wrong';
        transcript = 'Could not complete your request.\n$error';
        step = -1;
      });

      toast(context, 'MailMind could not process your request.');
    }
  }

  @override
  void dispose() {
    _speech.cancel();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Observe((context) {
        final c = MM.of(context);
        final w = MediaQuery.of(context).size.width;

        return Column(
          children: [
            const PageHeader('Good morning, Alex'),

            MCard(
              child: Column(
                children: [
                  VoiceSphere(
                    mode: mode,
                    size: w < 340 ? 250 : 300,
                    onTap: _tapSphere,
                  ),

                  Text(
                    status,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 6,
                      horizontal: 12,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 520,
                      ),
                      child: Text(
                        transcript,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.mu),
                      ),
                    ),
                  ),

                  if (step >= 0)
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        for (var i = 0; i < _steps.length; i++)
                          Tag(
                            i < step
                                ? '✓ ${_steps[i]}'
                                : _steps[i],
                            color: i < step
                                ? MM.ok
                                : i == step
                                    ? MM.ac2
                                    : null,
                          ),
                      ],
                    ),

                  const SizedBox(height: 10),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final q in _prompts)
                        ActionChip(
                          label: Text(
                            q,
                            style: const TextStyle(fontSize: 12),
                          ),
                          onPressed: () => _ask(q),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            TwoCol(
              MCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Label('Daily briefing'),
                    const Text(
                      'You have 3 priority emails and 2 deadlines '
                      'this week. The Northwind renewal is the most '
                      'urgent — due Friday 17:00. Your calendar is '
                      'free from 14:00–16:00 today. I prepared 2 '
                      'drafts that need your approval.',
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _stat(c, '128', 'Emails processed'),
                        _stat(c, '9', 'Tasks extracted'),
                        _stat(c, '3', 'Deadlines'),
                        _stat(
                          c,
                          '${appState.approvals.length}',
                          'Awaiting',
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              MCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Label("Today's schedule"),
                    for (final e in const [
                      ('10:00', 'Design review'),
                      ('13:00', 'Client call — Northwind'),
                      ('16:30', '1:1 with Maya'),
                    ])
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 50,
                              child: Text(
                                e.$1,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Expanded(child: Text(e.$2)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              flexL: 2,
            ),

            const SizedBox(height: 14),

            TwoCol(
              MCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Label('Priority emails'),
                    for (var i = 0; i < 3; i++)
                      MailTile(
                        seedMails[i],
                        onTap: () => appState.openMailAt(i),
                      ),
                  ],
                ),
              ),

              MCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Label('Needs your approval'),
                    const ApprovalList(),
                    const SizedBox(height: 10),
                    const Label('Due soon'),
                    for (final t in appState.tasks.take(3))
                      TaskTile(t),
                  ],
                ),
              ),
              flexL: 6,
              flexR: 5,
            ),
          ],
        );
      });

  Widget _stat(MM c, String value, String label) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: c.s2,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: c.mu,
                ),
              ),
            ],
          ),
        ),
      );
}
