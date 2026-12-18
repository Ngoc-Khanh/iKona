#ifndef IKONA_MEDIA_REMOTE_HELPER_H
#define IKONA_MEDIA_REMOTE_HELPER_H

/// Runs the now-playing helper until stdin closes. Installed by `/usr/bin/perl` as an XSUB, so it must
/// never be called inside iKona itself: MediaRemote only answers an Apple-signed host process.
///
/// Protocol: one JSON object per line on stdout, `{"type":"nowPlaying",…}` or `{"type":"none"}`; one
/// command per line on stdin: `play`, `pause`, `toggle`, `next`, `previous`, `seek <seconds>`.
void ikona_mediaremote_run(void *perlInterpreter, void *perlCodeValue);

#endif
