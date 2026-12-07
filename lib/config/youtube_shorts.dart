/// The YouTube Shorts shown in "Shorts for You" on the Home page.
///
/// Paste the links here, one per line, for example:
///   'https://www.youtube.com/shorts/AbCdEfGhIjK',
/// Titles and pictures are loaded from YouTube by themselves. While this list
/// is empty the Home page shows the sample shorts instead.
const youtubeShortLinks = <String>[];

/// The channel whose Shorts are shown. When the backend server cannot be
/// reached, the app reads the channel's public feed from YouTube directly, so
/// the Shorts still play without the server.
const youtubeChannelId = 'UC45uKIjInv5YtfQWYhr_tEg';
