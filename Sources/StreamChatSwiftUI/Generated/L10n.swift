// Generated using SwiftGen — https://github.com/SwiftGen/SwiftGen

import Foundation

// MARK: - Strings

internal enum L10n {
  /// %d of %d
  internal static func currentSelection(_ p1: Int, _ p2: Int) -> String {
    return L10n.tr("Localizable", "current-selection", p1, p2)
  }

  internal enum Alert {
    internal enum Actions {
      /// Archive Channel
      internal static var archiveChannel: String { L10n.tr("Localizable", "alert.actions.archive-channel") }
      /// Archive Conversation
      internal static var archiveConversation: String { L10n.tr("Localizable", "alert.actions.archive-conversation") }
      /// Block User
      internal static var blockUser: String { L10n.tr("Localizable", "alert.actions.block-user") }
      /// Cancel
      internal static var cancel: String { L10n.tr("Localizable", "alert.actions.cancel") }
      /// Delete
      internal static var delete: String { L10n.tr("Localizable", "alert.actions.delete") }
      /// Are you sure you want to delete this conversation?
      internal static var deleteChannelMessage: String { L10n.tr("Localizable", "alert.actions.delete-channel-message") }
      /// Delete conversation
      internal static var deleteChannelTitle: String { L10n.tr("Localizable", "alert.actions.delete-channel-title") }
      /// Discard Changes
      internal static var discardChanges: String { L10n.tr("Localizable", "alert.actions.discard-changes") }
      /// End Poll
      internal static var endPoll: String { L10n.tr("Localizable", "alert.actions.endPoll") }
      /// Keep Editing
      internal static var keepEditing: String { L10n.tr("Localizable", "alert.actions.keep-editing") }
      /// Leave Conversation
      internal static var leaveConversation: String { L10n.tr("Localizable", "alert.actions.leave-conversation") }
      /// Leave
      internal static var leaveGroupButton: String { L10n.tr("Localizable", "alert.actions.leave-group-button") }
      /// Are you sure you want to leave this group?
      internal static var leaveGroupMessage: String { L10n.tr("Localizable", "alert.actions.leave-group-message") }
      /// Leave group
      internal static var leaveGroupTitle: String { L10n.tr("Localizable", "alert.actions.leave-group-title") }
      /// Mark as read
      internal static var markAsRead: String { L10n.tr("Localizable", "alert.actions.mark-as-read") }
      /// Mark as unread
      internal static var markAsUnread: String { L10n.tr("Localizable", "alert.actions.mark-as-unread") }
      /// Mute Channel
      internal static var muteChannel: String { L10n.tr("Localizable", "alert.actions.mute-channel") }
      /// Are you sure you want to mute this
      internal static var muteChannelTitle: String { L10n.tr("Localizable", "alert.actions.mute-channel-title") }
      /// Mute User
      internal static var muteUser: String { L10n.tr("Localizable", "alert.actions.mute-user") }
      /// OK
      internal static var ok: String { L10n.tr("Localizable", "alert.actions.ok") }
      /// Send
      internal static var send: String { L10n.tr("Localizable", "alert.actions.send") }
      /// Unarchive Channel
      internal static var unarchiveChannel: String { L10n.tr("Localizable", "alert.actions.unarchive-channel") }
      /// Unarchive Conversation
      internal static var unarchiveConversation: String { L10n.tr("Localizable", "alert.actions.unarchive-conversation") }
      /// Unblock User
      internal static var unblockUser: String { L10n.tr("Localizable", "alert.actions.unblock-user") }
      /// Unmute Channel
      internal static var unmuteChannel: String { L10n.tr("Localizable", "alert.actions.unmute-channel") }
      /// Are you sure you want to unmute this
      internal static var unmuteChannelTitle: String { L10n.tr("Localizable", "alert.actions.unmute-channel-title") }
      /// Unmute User
      internal static var unmuteUser: String { L10n.tr("Localizable", "alert.actions.unmute-user") }
      /// Update
      internal static var update: String { L10n.tr("Localizable", "alert.actions.update") }
      /// View info
      internal static var viewInfoTitle: String { L10n.tr("Localizable", "alert.actions.view-info-title") }
    }
    internal enum Error {
      /// The operation couldn't be completed.
      internal static var message: String { L10n.tr("Localizable", "alert.error.message") }
      /// Something went wrong.
      internal static var title: String { L10n.tr("Localizable", "alert.error.title") }
    }
    internal enum Message {
      /// Do you want to end this poll now? Nobody will be able to vote in this poll anymore.
      internal static var endPoll: String { L10n.tr("Localizable", "alert.message.end-poll") }
    }
    internal enum TextField {
      /// Your comment
      internal static var pollAddComment: String { L10n.tr("Localizable", "alert.text-field.poll-add-comment") }
      /// Enter a new option
      internal static var pollsNewOption: String { L10n.tr("Localizable", "alert.text-field.polls-new-option") }
    }
    internal enum Title {
      /// Add a Comment
      internal static var addComment: String { L10n.tr("Localizable", "alert.title.add-comment") }
      /// End this poll?
      internal static var endPoll: String { L10n.tr("Localizable", "alert.title.end-poll") }
      /// Suggest an option
      internal static var suggestAnOption: String { L10n.tr("Localizable", "alert.title.suggest-an-option") }
    }
  }

  internal enum Attachment {
    /// Attachment size exceed the limit.
    internal static var maxSizeExceeded: String { L10n.tr("Localizable", "attachment.max-size-exceeded") }
    internal enum MaxSize {
      /// Please select a smaller attachment.
      internal static var message: String { L10n.tr("Localizable", "attachment.max-size.message") }
      /// Attachment size exceed the limit
      internal static var title: String { L10n.tr("Localizable", "attachment.max-size.title") }
    }
  }

  internal enum Channel {
    internal enum Error {
      /// Oops, something went wrong
      internal static var message: String { L10n.tr("Localizable", "channel.error.message") }
      /// Try Again
      internal static var retry: String { L10n.tr("Localizable", "channel.error.retry") }
      /// Error
      internal static var title: String { L10n.tr("Localizable", "channel.error.title") }
    }
    internal enum Header {
      internal enum Info {
        /// Channel info
        internal static var title: String { L10n.tr("Localizable", "channel.header.info.title") }
      }
    }
    internal enum Item {
      /// Audio
      internal static var audio: String { L10n.tr("Localizable", "channel.item.audio") }
      /// No messages yet
      internal static var emptyMessages: String { L10n.tr("Localizable", "channel.item.empty-messages") }
      /// File
      internal static var file: String { L10n.tr("Localizable", "channel.item.file") }
      /// Giphy
      internal static var giphy: String { L10n.tr("Localizable", "channel.item.giphy") }
      /// Message failed to send
      internal static var messageFailedToSend: String { L10n.tr("Localizable", "channel.item.message-failed-to-send") }
      /// Mute
      internal static var mute: String { L10n.tr("Localizable", "channel.item.mute") }
      /// Channel is muted
      internal static var muted: String { L10n.tr("Localizable", "channel.item.muted") }
      /// Photo
      internal static var photo: String { L10n.tr("Localizable", "channel.item.photo") }
      /// Poll
      internal static var poll: String { L10n.tr("Localizable", "channel.item.poll") }
      /// %@ created:
      internal static func pollSomeoneCreated(_ p1: Any) -> String {
        return L10n.tr("Localizable", "channel.item.poll-someone-created", String(describing: p1))
      }
      /// %@ voted:
      internal static func pollSomeoneVoted(_ p1: Any) -> String {
        return L10n.tr("Localizable", "channel.item.poll-someone-voted", String(describing: p1))
      }
      /// You created:
      internal static var pollYouCreated: String { L10n.tr("Localizable", "channel.item.poll-you-created") }
      /// You voted:
      internal static var pollYouVoted: String { L10n.tr("Localizable", "channel.item.poll-you-voted") }
      /// Remove User
      internal static var removeUser: String { L10n.tr("Localizable", "channel.item.remove-user") }
      /// Are you sure you want to remove %@ from %@?
      internal static func removeUserConfirmationMessage(_ p1: Any, _ p2: Any) -> String {
        return L10n.tr("Localizable", "channel.item.remove-user-confirmation-message", String(describing: p1), String(describing: p2))
      }
      /// Remove User
      internal static var removeUserConfirmationTitle: String { L10n.tr("Localizable", "channel.item.remove-user-confirmation-title") }
      /// Send Direct Message
      internal static var sendDirectMessage: String { L10n.tr("Localizable", "channel.item.send-direct-message") }
      /// Typing
      internal static var typing: String { L10n.tr("Localizable", "channel.item.typing") }
      /// are typing ...
      internal static var typingPlural: String { L10n.tr("Localizable", "channel.item.typing-plural") }
      /// is typing ...
      internal static var typingSingular: String { L10n.tr("Localizable", "channel.item.typing-singular") }
      /// Unmute
      internal static var unmute: String { L10n.tr("Localizable", "channel.item.unmute") }
      /// Video
      internal static var video: String { L10n.tr("Localizable", "channel.item.video") }
      /// Voice Message
      internal static var voiceMessage: String { L10n.tr("Localizable", "channel.item.voice-message") }
      /// You
      internal static var you: String { L10n.tr("Localizable", "channel.item.you") }
      internal enum Accessibility {
        /// direct message
        internal static var directMessage: String { L10n.tr("Localizable", "channel.item.accessibility.direct-message") }
        /// Draft message: %@
        internal static func draft(_ p1: Any) -> String {
          return L10n.tr("Localizable", "channel.item.accessibility.draft", String(describing: p1))
        }
        /// group chat
        internal static var groupChat: String { L10n.tr("Localizable", "channel.item.accessibility.group-chat") }
        /// Last message from %1$@ at %2$@: %3$@
        internal static func lastMessage(_ p1: Any, _ p2: Any, _ p3: Any) -> String {
          return L10n.tr("Localizable", "channel.item.accessibility.last-message", String(describing: p1), String(describing: p2), String(describing: p3))
        }
        /// Last message %@
        internal static func lastMessageTime(_ p1: Any) -> String {
          return L10n.tr("Localizable", "channel.item.accessibility.last-message-time", String(describing: p1))
        }
        /// Last message from %1$@ at %2$@, %3$@: %4$@
        internal static func lastMessageWithStatus(_ p1: Any, _ p2: Any, _ p3: Any, _ p4: Any) -> String {
          return L10n.tr("Localizable", "channel.item.accessibility.last-message-with-status", String(describing: p1), String(describing: p2), String(describing: p3), String(describing: p4))
        }
        /// Marked as unread
        internal static var markedAsUnread: String { L10n.tr("Localizable", "channel.item.accessibility.marked-as-unread") }
        /// Plural format key: "%#@members@"
        internal static func memberCount(_ p1: Int) -> String {
          return L10n.tr("Localizable", "channel.item.accessibility.member-count", p1)
        }
        /// Muted
        internal static var muted: String { L10n.tr("Localizable", "channel.item.accessibility.muted") }
        /// Opens the conversation
        internal static var openHint: String { L10n.tr("Localizable", "channel.item.accessibility.open-hint") }
        /// sent
        internal static var sent: String { L10n.tr("Localizable", "channel.item.accessibility.sent") }
        /// sent and read
        internal static var sentAndRead: String { L10n.tr("Localizable", "channel.item.accessibility.sent-and-read") }
        /// Plural format key: "%#@unread@"
        internal static func unreadCount(_ p1: Int) -> String {
          return L10n.tr("Localizable", "channel.item.accessibility.unread-count", p1)
        }
        /// you
        internal static var you: String { L10n.tr("Localizable", "channel.item.accessibility.you") }
      }
    }
    internal enum List {
      internal enum ScrollToBottom {
        /// Scroll to bottom
        internal static var title: String { L10n.tr("Localizable", "channel.list.scroll-to-bottom.title") }
      }
    }
    internal enum Name {
      /// and
      internal static var and: String { L10n.tr("Localizable", "channel.name.and") }
      /// and %@ more
      internal static func andXMore(_ p1: Any) -> String {
        return L10n.tr("Localizable", "channel.name.andXMore", String(describing: p1))
      }
      /// user
      internal static var directMessage: String { L10n.tr("Localizable", "channel.name.direct-message") }
      /// group
      internal static var group: String { L10n.tr("Localizable", "channel.name.group") }
      /// NoChannel
      internal static var missing: String { L10n.tr("Localizable", "channel.name.missing") }
    }
    internal enum NoContent {
      /// How about sending your first message to a friend?
      internal static var message: String { L10n.tr("Localizable", "channel.no-content.message") }
      /// Start a chat
      internal static var start: String { L10n.tr("Localizable", "channel.no-content.start") }
      /// Let's start chatting
      internal static var title: String { L10n.tr("Localizable", "channel.no-content.title") }
    }
  }

  internal enum ChatInfo {
    /// Edit
    internal static var edit: String { L10n.tr("Localizable", "chat-info.edit") }
    internal enum Contact {
      /// Contact Info
      internal static var title: String { L10n.tr("Localizable", "chat-info.contact.title") }
    }
    internal enum Edit {
      /// Group name
      internal static var groupName: String { L10n.tr("Localizable", "chat-info.edit.group-name") }
      /// Save
      internal static var save: String { L10n.tr("Localizable", "chat-info.edit.save") }
      /// Upload
      internal static var upload: String { L10n.tr("Localizable", "chat-info.edit.upload") }
      internal enum Picture {
        /// Take Photo
        internal static var camera: String { L10n.tr("Localizable", "chat-info.edit.picture.camera") }
        /// Choose Image
        internal static var library: String { L10n.tr("Localizable", "chat-info.edit.picture.library") }
        /// Reset Picture
        internal static var reset: String { L10n.tr("Localizable", "chat-info.edit.picture.reset") }
        /// Edit Group Picture
        internal static var title: String { L10n.tr("Localizable", "chat-info.edit.picture.title") }
      }
    }
    internal enum Files {
      /// Files sent in this chat will appear here.
      internal static var emptyDesc: String { L10n.tr("Localizable", "chat-info.files.empty-desc") }
      /// No files
      internal static var emptyTitle: String { L10n.tr("Localizable", "chat-info.files.empty-title") }
      /// Files
      internal static var title: String { L10n.tr("Localizable", "chat-info.files.title") }
    }
    internal enum Group {
      /// Group Info
      internal static var title: String { L10n.tr("Localizable", "chat-info.group.title") }
    }
    internal enum Media {
      /// Photos or videos sent in this chat will appear here.
      internal static var emptyDesc: String { L10n.tr("Localizable", "chat-info.media.empty-desc") }
      /// No media
      internal static var emptyTitle: String { L10n.tr("Localizable", "chat-info.media.empty-title") }
      /// Photos & Videos
      internal static var title: String { L10n.tr("Localizable", "chat-info.media.title") }
    }
    internal enum Member {
      /// Admin
      internal static var admin: String { L10n.tr("Localizable", "chat-info.member.admin") }
      /// Muted
      internal static var muted: String { L10n.tr("Localizable", "chat-info.member.muted") }
    }
    internal enum Members {
      /// Add
      internal static var add: String { L10n.tr("Localizable", "chat-info.members.add") }
      /// Add Members
      internal static var addMembersTitle: String { L10n.tr("Localizable", "chat-info.members.add-members-title") }
      /// Already a member
      internal static var alreadyMember: String { L10n.tr("Localizable", "chat-info.members.already-member") }
      /// Plural format key: "%#@members@"
      internal static func count(_ p1: Int) -> String {
        return L10n.tr("Localizable", "chat-info.members.count", p1)
      }
      /// Members
      internal static var title: String { L10n.tr("Localizable", "chat-info.members.title") }
    }
    internal enum Mute {
      /// Mute Group
      internal static var group: String { L10n.tr("Localizable", "chat-info.mute.group") }
      /// Mute User
      internal static var user: String { L10n.tr("Localizable", "chat-info.mute.user") }
    }
    internal enum PinnedMessages {
      /// Long-press an important message and choose Pin to conversation.
      internal static var emptyDesc: String { L10n.tr("Localizable", "chat-info.pinned-messages.empty-desc") }
      /// No pinned messages
      internal static var emptyTitle: String { L10n.tr("Localizable", "chat-info.pinned-messages.empty-title") }
      /// Pinned Messages
      internal static var title: String { L10n.tr("Localizable", "chat-info.pinned-messages.title") }
    }
    internal enum Rename {
      /// NAME
      internal static var name: String { L10n.tr("Localizable", "chat-info.rename.name") }
      /// Add a group name
      internal static var placeholder: String { L10n.tr("Localizable", "chat-info.rename.placeholder") }
    }
    internal enum ScheduledMessages {
      /// Scheduled Messages
      internal static var title: String { L10n.tr("Localizable", "chat-info.scheduled-messages.title") }
    }
    internal enum Users {
      /// %@ more
      internal static func loadMore(_ p1: Any) -> String {
        return L10n.tr("Localizable", "chat-info.users.loadMore", String(describing: p1))
      }
      /// View all
      internal static var viewAll: String { L10n.tr("Localizable", "chat-info.users.view-all") }
    }
  }

  internal enum Composer {
    internal enum Accessibility {
      /// Send options
      internal static var sendOptions: String { L10n.tr("Localizable", "composer.accessibility.send-options") }
    }
    internal enum Attachment {
      internal enum Accessibility {
        /// Close attachments
        internal static var close: String { L10n.tr("Localizable", "composer.attachment.accessibility.close") }
        /// Add attachment
        internal static var `open`: String { L10n.tr("Localizable", "composer.attachment.accessibility.open") }
      }
    }
    internal enum AudioRecording {
      /// Start recording audio message
      internal static var start: String { L10n.tr("Localizable", "composer.audio-recording.start") }
      /// Stop recording audio message
      internal static var stop: String { L10n.tr("Localizable", "composer.audio-recording.stop") }
    }
    internal enum Camera {
      /// Change in Settings
      internal static var accessSettings: String { L10n.tr("Localizable", "composer.camera.access-settings") }
      /// You have not granted access to your camera
      internal static var noAccess: String { L10n.tr("Localizable", "composer.camera.no-access") }
      /// Open Camera
      internal static var openCamera: String { L10n.tr("Localizable", "composer.camera.open-camera") }
      /// Take a photo and share
      internal static var takePhoto: String { L10n.tr("Localizable", "composer.camera.take-photo") }
    }
    internal enum Checkmark {
      /// Also send in channel
      internal static var channelReply: String { L10n.tr("Localizable", "composer.checkmark.channel-reply") }
    }
    internal enum Command {
      internal enum Sent {
        /// %@ command sent
        internal static func accessibilityAnnouncement(_ p1: Any) -> String {
          return L10n.tr("Localizable", "composer.command.sent.accessibility-announcement", String(describing: p1))
        }
      }
    }
    internal enum Commands {
      /// Giphy
      internal static var giphy: String { L10n.tr("Localizable", "composer.commands.giphy") }
      /// Mute
      internal static var mute: String { L10n.tr("Localizable", "composer.commands.mute") }
      /// Unmute
      internal static var unmute: String { L10n.tr("Localizable", "composer.commands.unmute") }
      internal enum Format {
        /// text
        internal static var text: String { L10n.tr("Localizable", "composer.commands.format.text") }
        /// @username
        internal static var username: String { L10n.tr("Localizable", "composer.commands.format.username") }
      }
      internal enum Giphy {
        /// Post a random gif to the channel
        internal static var description: String { L10n.tr("Localizable", "composer.commands.giphy.description") }
      }
      internal enum Mute {
        /// Muted %@
        internal static func confirmation(_ p1: Any) -> String {
          return L10n.tr("Localizable", "composer.commands.mute.confirmation", String(describing: p1))
        }
        /// Mute a user
        internal static var description: String { L10n.tr("Localizable", "composer.commands.mute.description") }
      }
      internal enum Unmute {
        /// Unmuted %@
        internal static func confirmation(_ p1: Any) -> String {
          return L10n.tr("Localizable", "composer.commands.unmute.confirmation", String(describing: p1))
        }
        /// Unmute a user
        internal static var description: String { L10n.tr("Localizable", "composer.commands.unmute.description") }
      }
    }
    internal enum Files {
      /// Add more files
      internal static var addMore: String { L10n.tr("Localizable", "composer.files.add-more") }
      /// Open Files
      internal static var openFiles: String { L10n.tr("Localizable", "composer.files.open-files") }
      /// Select files to share
      internal static var selectFiles: String { L10n.tr("Localizable", "composer.files.select-files") }
    }
    internal enum Images {
      /// Change in Settings
      internal static var accessSettings: String { L10n.tr("Localizable", "composer.images.access-settings") }
      /// You have not granted access to the photo library.
      internal static var noAccessLibrary: String { L10n.tr("Localizable", "composer.images.no-access-library") }
    }
    internal enum MediaPicker {
      internal enum Accessibility {
        /// Photo
        internal static var photo: String { L10n.tr("Localizable", "composer.media-picker.accessibility.photo") }
        /// Photo added to message
        internal static var photoAdded: String { L10n.tr("Localizable", "composer.media-picker.accessibility.photo-added") }
        /// Photo removed from message
        internal static var photoRemoved: String { L10n.tr("Localizable", "composer.media-picker.accessibility.photo-removed") }
        /// Video, %@
        internal static func video(_ p1: Any) -> String {
          return L10n.tr("Localizable", "composer.media-picker.accessibility.video", String(describing: p1))
        }
        /// Video added to message
        internal static var videoAdded: String { L10n.tr("Localizable", "composer.media-picker.accessibility.video-added") }
        /// Video removed from message
        internal static var videoRemoved: String { L10n.tr("Localizable", "composer.media-picker.accessibility.video-removed") }
      }
    }
    internal enum Picker {
      /// Cancel
      internal static var cancel: String { L10n.tr("Localizable", "composer.picker.cancel") }
      /// File
      internal static var file: String { L10n.tr("Localizable", "composer.picker.file") }
      /// Photo or Video
      internal static var media: String { L10n.tr("Localizable", "composer.picker.media") }
      /// Attachment pickers
      internal static var showAll: String { L10n.tr("Localizable", "composer.picker.show-all") }
      /// Choose attachment type: 
      internal static var title: String { L10n.tr("Localizable", "composer.picker.title") }
    }
    internal enum Placeholder {
      /// Search GIFs
      internal static var giphy: String { L10n.tr("Localizable", "composer.placeholder.giphy") }
      /// Message
      internal static var message: String { L10n.tr("Localizable", "composer.placeholder.message") }
      /// You can't send messages in this channel
      internal static var messageDisabled: String { L10n.tr("Localizable", "composer.placeholder.messageDisabled") }
      /// Slow mode, wait %ds...
      internal static func slowMode(_ p1: Int) -> String {
        return L10n.tr("Localizable", "composer.placeholder.slow-mode", p1)
      }
    }
    internal enum Polls {
      /// Are you sure you want to discard your poll?
      internal static var actionSheetDiscardTitle: String { L10n.tr("Localizable", "composer.polls.action-sheet-discard-title") }
      /// Add a comment
      internal static var addComment: String { L10n.tr("Localizable", "composer.polls.add-comment") }
      /// Add an option
      internal static var addOption: String { L10n.tr("Localizable", "composer.polls.add-option") }
      /// Allow others to add comments
      internal static var allowOthersToAddComments: String { L10n.tr("Localizable", "composer.polls.allow-others-to-add-comments") }
      /// Anonymous poll
      internal static var anonymousPoll: String { L10n.tr("Localizable", "composer.polls.anonymous-poll") }
      /// Ask a question
      internal static var askQuestion: String { L10n.tr("Localizable", "composer.polls.askQuestion") }
      /// Create Poll
      internal static var createPoll: String { L10n.tr("Localizable", "composer.polls.create-poll") }
      /// Create a poll and share
      internal static var createPollDescription: String { L10n.tr("Localizable", "composer.polls.create-poll-description") }
      /// Option already exists
      internal static var duplicateOption: String { L10n.tr("Localizable", "composer.polls.duplicate-option") }
      /// Hide who voted
      internal static var hideWhoVoted: String { L10n.tr("Localizable", "composer.polls.hide-who-voted") }
      /// Let others add options
      internal static var letOthersAddOptions: String { L10n.tr("Localizable", "composer.polls.let-others-add-options") }
      /// Limit votes per person
      internal static var maximumVotesPerPerson: String { L10n.tr("Localizable", "composer.polls.maximum-votes-per-person") }
      /// Multiple votes
      internal static var multipleAnswers: String { L10n.tr("Localizable", "composer.polls.multiple-answers") }
      /// Options
      internal static var options: String { L10n.tr("Localizable", "composer.polls.options") }
      /// Question
      internal static var question: String { L10n.tr("Localizable", "composer.polls.question") }
      /// Select more than one option
      internal static var selectMoreThanOneOption: String { L10n.tr("Localizable", "composer.polls.select-more-than-one-option") }
      /// Suggest an option
      internal static var suggestOption: String { L10n.tr("Localizable", "composer.polls.suggest-option") }
      /// Choose between 2–10 options
      internal static var typeNumberMinMaxRange: String { L10n.tr("Localizable", "composer.polls.type-number-min-max-range") }
      internal enum Accessibility {
        /// Decrease vote limit
        internal static var decreaseVoteLimit: String { L10n.tr("Localizable", "composer.polls.accessibility.decrease-vote-limit") }
        /// Increase vote limit
        internal static var increaseVoteLimit: String { L10n.tr("Localizable", "composer.polls.accessibility.increase-vote-limit") }
        /// Poll added to message
        internal static var pollAdded: String { L10n.tr("Localizable", "composer.polls.accessibility.poll-added") }
        /// Reorder option
        internal static var reorderOption: String { L10n.tr("Localizable", "composer.polls.accessibility.reorder-option") }
        /// Option %1$lld of %2$lld
        internal static func reorderOptionPosition(_ p1: Int, _ p2: Int) -> String {
          return L10n.tr("Localizable", "composer.polls.accessibility.reorder-option-position", p1, p2)
        }
        /// Save Poll
        internal static var saveButton: String { L10n.tr("Localizable", "composer.polls.accessibility.save-button") }
        /// Vote limit
        internal static var voteLimit: String { L10n.tr("Localizable", "composer.polls.accessibility.vote-limit") }
      }
    }
    internal enum Quoted {
      /// Audio
      internal static var audio: String { L10n.tr("Localizable", "composer.quoted.audio") }
      /// Dismiss quote
      internal static var dismiss: String { L10n.tr("Localizable", "composer.quoted.dismiss") }
      /// File
      internal static var file: String { L10n.tr("Localizable", "composer.quoted.file") }
      /// %d files
      internal static func files(_ p1: Int) -> String {
        return L10n.tr("Localizable", "composer.quoted.files", p1)
      }
      /// Giphy
      internal static var giphy: String { L10n.tr("Localizable", "composer.quoted.giphy") }
      /// Photo
      internal static var photo: String { L10n.tr("Localizable", "composer.quoted.photo") }
      /// %d photos
      internal static func photos(_ p1: Int) -> String {
        return L10n.tr("Localizable", "composer.quoted.photos", p1)
      }
      /// Reply to %@
      internal static func replyTo(_ p1: Any) -> String {
        return L10n.tr("Localizable", "composer.quoted.replyTo", String(describing: p1))
      }
      /// Video
      internal static var video: String { L10n.tr("Localizable", "composer.quoted.video") }
      /// %d videos
      internal static func videos(_ p1: Int) -> String {
        return L10n.tr("Localizable", "composer.quoted.videos", p1)
      }
      /// Voice message
      internal static var voiceMessage: String { L10n.tr("Localizable", "composer.quoted.voiceMessage") }
      /// Voice message (%@)
      internal static func voiceMessageWithDuration(_ p1: Any) -> String {
        return L10n.tr("Localizable", "composer.quoted.voiceMessageWithDuration", String(describing: p1))
      }
    }
    internal enum Recording {
      /// Recording stopped
      internal static var recordingStopped: String { L10n.tr("Localizable", "composer.recording.recordingStopped") }
      /// Slide to cancel
      internal static var slideToCancel: String { L10n.tr("Localizable", "composer.recording.slide-to-cancel") }
      /// Hold to record. Release to send.
      internal static var tip: String { L10n.tr("Localizable", "composer.recording.tip") }
      /// Hold to record. Release to save.
      internal static var tipSave: String { L10n.tr("Localizable", "composer.recording.tipSave") }
      /// Voice message deleted
      internal static var voiceMessageDeleted: String { L10n.tr("Localizable", "composer.recording.voiceMessageDeleted") }
    }
    internal enum ScheduleMessage {
      /// Custom time
      internal static var customTime: String { L10n.tr("Localizable", "composer.schedule-message.custom-time") }
      /// You've reached your limit of %d scheduled messages.
      internal static func limitNotice(_ p1: Int) -> String {
        return L10n.tr("Localizable", "composer.schedule-message.limit-notice", p1)
      }
      /// Limit reached (%d max)
      internal static func limitReached(_ p1: Int) -> String {
        return L10n.tr("Localizable", "composer.schedule-message.limit-reached", p1)
      }
      /// Schedule message
      internal static var title: String { L10n.tr("Localizable", "composer.schedule-message.title") }
      internal enum Accessibility {
        /// Message scheduled for %@
        internal static func scheduled(_ p1: Any) -> String {
          return L10n.tr("Localizable", "composer.schedule-message.accessibility.scheduled", String(describing: p1))
        }
      }
      internal enum Error {
        /// This message was already sent
        internal static var alreadySent: String { L10n.tr("Localizable", "composer.schedule-message.error.already-sent") }
      }
      internal enum Note {
        /// %1$d of %2$d scheduled in this channel
        internal static func count(_ p1: Int, _ p2: Int) -> String {
          return L10n.tr("Localizable", "composer.schedule-message.note.count", p1, p2)
        }
        /// Sent in your time zone (%@)
        internal static func timeZone(_ p1: Any) -> String {
          return L10n.tr("Localizable", "composer.schedule-message.note.time-zone", String(describing: p1))
        }
      }
      internal enum Preview {
        /// Message to %@
        internal static func messageTo(_ p1: Any) -> String {
          return L10n.tr("Localizable", "composer.schedule-message.preview.message-to", String(describing: p1))
        }
      }
    }
    internal enum ScheduledMessagesBanner {
      /// Plural format key: "%#@messages@"
      internal static func count(_ p1: Int) -> String {
        return L10n.tr("Localizable", "composer.scheduled-messages-banner.count", p1)
      }
      /// %d failed to send
      internal static func failed(_ p1: Int) -> String {
        return L10n.tr("Localizable", "composer.scheduled-messages-banner.failed", p1)
      }
      /// %1$d of %2$d scheduled messages
      internal static func limit(_ p1: Int, _ p2: Int) -> String {
        return L10n.tr("Localizable", "composer.scheduled-messages-banner.limit", p1, p2)
      }
      /// Scheduled for %@
      internal static func scheduledFor(_ p1: Any) -> String {
        return L10n.tr("Localizable", "composer.scheduled-messages-banner.scheduled-for", String(describing: p1))
      }
      /// View
      internal static var view: String { L10n.tr("Localizable", "composer.scheduled-messages-banner.view") }
      /// View all
      internal static var viewAll: String { L10n.tr("Localizable", "composer.scheduled-messages-banner.view-all") }
    }
    internal enum Suggestions {
      internal enum Commands {
        /// Instant Commands, %d options
        internal static func accessibilityAnnouncement(_ p1: Int) -> String {
          return L10n.tr("Localizable", "composer.suggestions.commands.accessibility-announcement", p1)
        }
        /// Instant Commands
        internal static var header: String { L10n.tr("Localizable", "composer.suggestions.commands.header") }
      }
      internal enum Mentions {
        /// Mention suggestions, %d results
        internal static func accessibilityAnnouncement(_ p1: Int) -> String {
          return L10n.tr("Localizable", "composer.suggestions.mentions.accessibility-announcement", p1)
        }
        /// %1$@, %2$d of %3$d
        internal static func accessibilityLabel(_ p1: Any, _ p2: Int, _ p3: Int) -> String {
          return L10n.tr("Localizable", "composer.suggestions.mentions.accessibility-label", String(describing: p1), p2, p3)
        }
        internal enum Channel {
          /// Notify everyone in this channel
          internal static var description: String { L10n.tr("Localizable", "composer.suggestions.mentions.channel.description") }
          /// channel
          internal static var text: String { L10n.tr("Localizable", "composer.suggestions.mentions.channel.text") }
          /// @channel
          internal static var title: String { L10n.tr("Localizable", "composer.suggestions.mentions.channel.title") }
        }
        internal enum Group {
          /// %d members
          internal static func members(_ p1: Int) -> String {
            return L10n.tr("Localizable", "composer.suggestions.mentions.group.members", p1)
          }
        }
        internal enum Here {
          /// Notify online members
          internal static var description: String { L10n.tr("Localizable", "composer.suggestions.mentions.here.description") }
          /// here
          internal static var text: String { L10n.tr("Localizable", "composer.suggestions.mentions.here.text") }
          /// @here
          internal static var title: String { L10n.tr("Localizable", "composer.suggestions.mentions.here.title") }
        }
        internal enum Role {
          /// Notify all %@ members
          internal static func description(_ p1: Any) -> String {
            return L10n.tr("Localizable", "composer.suggestions.mentions.role.description", String(describing: p1))
          }
        }
      }
      internal enum User {
        /// %1$@, user, %2$d of %3$d
        internal static func accessibilityLabel(_ p1: Any, _ p2: Int, _ p3: Int) -> String {
          return L10n.tr("Localizable", "composer.suggestions.user.accessibility-label", String(describing: p1), p2, p3)
        }
      }
    }
    internal enum Title {
      /// Edit Message
      internal static var edit: String { L10n.tr("Localizable", "composer.title.edit") }
      /// Edit scheduled message
      internal static var editScheduled: String { L10n.tr("Localizable", "composer.title.edit-scheduled") }
      /// Reply to Message
      internal static var reply: String { L10n.tr("Localizable", "composer.title.reply") }
      /// Save
      internal static var save: String { L10n.tr("Localizable", "composer.title.save") }
    }
  }

  internal enum Dates {
    /// last seen %d days ago
    internal static func timeAgoDaysPlural(_ p1: Int) -> String {
      return L10n.tr("Localizable", "dates.time-ago-days-plural", p1)
    }
    /// last seen one day ago
    internal static var timeAgoDaysSingular: String { L10n.tr("Localizable", "dates.time-ago-days-singular") }
    /// last seen %d hours ago
    internal static func timeAgoHoursPlural(_ p1: Int) -> String {
      return L10n.tr("Localizable", "dates.time-ago-hours-plural", p1)
    }
    /// last seen one hour ago
    internal static var timeAgoHoursSingular: String { L10n.tr("Localizable", "dates.time-ago-hours-singular") }
    /// last seen %d minutes ago
    internal static func timeAgoMinutesPlural(_ p1: Int) -> String {
      return L10n.tr("Localizable", "dates.time-ago-minutes-plural", p1)
    }
    /// last seen one minute ago
    internal static var timeAgoMinutesSingular: String { L10n.tr("Localizable", "dates.time-ago-minutes-singular") }
    /// last seen %d months ago
    internal static func timeAgoMonthsPlural(_ p1: Int) -> String {
      return L10n.tr("Localizable", "dates.time-ago-months-plural", p1)
    }
    /// last seen one month ago
    internal static var timeAgoMonthsSingular: String { L10n.tr("Localizable", "dates.time-ago-months-singular") }
    /// last seen %d seconds ago
    internal static func timeAgoSecondsPlural(_ p1: Int) -> String {
      return L10n.tr("Localizable", "dates.time-ago-seconds-plural", p1)
    }
    /// last seen just one second ago
    internal static var timeAgoSecondsSingular: String { L10n.tr("Localizable", "dates.time-ago-seconds-singular") }
    /// last seen %d weeks ago
    internal static func timeAgoWeeksPlural(_ p1: Int) -> String {
      return L10n.tr("Localizable", "dates.time-ago-weeks-plural", p1)
    }
    /// last seen one week ago
    internal static var timeAgoWeeksSingular: String { L10n.tr("Localizable", "dates.time-ago-weeks-singular") }
    /// Today
    internal static var today: String { L10n.tr("Localizable", "dates.today") }
  }

  internal enum Message {
    /// Message deleted
    internal static var deletedMessagePlaceholder: String { L10n.tr("Localizable", "message.deleted-message-placeholder") }
    /// Only visible to you
    internal static var onlyVisibleToYou: String { L10n.tr("Localizable", "message.only-visible-to-you") }
    /// Show Original
    internal static var showOriginal: String { L10n.tr("Localizable", "message.showOriginal") }
    /// Show Translation
    internal static var showTranslation: String { L10n.tr("Localizable", "message.showTranslation") }
    /// Translated to %@
    internal static func translatedTo(_ p1: Any) -> String {
      return L10n.tr("Localizable", "message.translatedTo", String(describing: p1))
    }
    internal enum Accessibility {
      /// Message actions
      internal static var actions: String { L10n.tr("Localizable", "message.accessibility.actions") }
      /// Audio file %1$@ from %2$@, %3$@, at %4$@. Activate to play.
      internal static func audio(_ p1: Any, _ p2: Any, _ p3: Any, _ p4: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.audio", String(describing: p1), String(describing: p2), String(describing: p3), String(describing: p4))
      }
      /// Your audio file %1$@, %2$@, at %3$@. Activate to play.
      internal static func audioOwn(_ p1: Any, _ p2: Any, _ p3: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.audio-own", String(describing: p1), String(describing: p2), String(describing: p3))
      }
      /// Your audio file %1$@, at %2$@. Activate to play.
      internal static func audioOwnWithoutDuration(_ p1: Any, _ p2: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.audio-own-without-duration", String(describing: p1), String(describing: p2))
      }
      /// Audio file %1$@ from %2$@, at %3$@. Activate to play.
      internal static func audioWithoutDuration(_ p1: Any, _ p2: Any, _ p3: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.audio-without-duration", String(describing: p1), String(describing: p2), String(describing: p3))
      }
      /// Image from %1$@, sent at %2$@. Activate to open.
      internal static func image(_ p1: Any, _ p2: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.image", String(describing: p1), String(describing: p2))
      }
      /// Your image, sent at %1$@. Activate to open.
      internal static func imageOwn(_ p1: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.image-own", String(describing: p1))
      }
      /// Your image. Activate to open.
      internal static var imageOwnWithoutTimestamp: String { L10n.tr("Localizable", "message.accessibility.image-own-without-timestamp") }
      /// Image from %1$@. Activate to open.
      internal static func imageWithoutTimestamp(_ p1: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.image-without-timestamp", String(describing: p1))
      }
      /// Playback speed
      internal static var playbackSpeed: String { L10n.tr("Localizable", "message.accessibility.playback-speed") }
      /// at %@
      internal static func sentTime(_ p1: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.sent-time", String(describing: p1))
      }
      /// delivered
      internal static var statusDelivered: String { L10n.tr("Localizable", "message.accessibility.status-delivered") }
      /// played
      internal static var statusPlayed: String { L10n.tr("Localizable", "message.accessibility.status-played") }
      /// Plural format key: "%#@people@"
      internal static func statusPlayedBy(_ p1: Int) -> String {
        return L10n.tr("Localizable", "message.accessibility.status-played-by", p1)
      }
      /// read
      internal static var statusRead: String { L10n.tr("Localizable", "message.accessibility.status-read") }
      /// sent
      internal static var statusSent: String { L10n.tr("Localizable", "message.accessibility.status-sent") }
      /// System message: %@
      internal static func systemMessage(_ p1: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.system-message", String(describing: p1))
      }
      /// Video from %1$@, sent at %2$@. Activate to play.
      internal static func video(_ p1: Any, _ p2: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.video", String(describing: p1), String(describing: p2))
      }
      /// Your video, sent at %1$@. Activate to play.
      internal static func videoOwn(_ p1: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.video-own", String(describing: p1))
      }
      /// Your video, %1$@, sent at %2$@. Activate to play.
      internal static func videoOwnWithDuration(_ p1: Any, _ p2: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.video-own-with-duration", String(describing: p1), String(describing: p2))
      }
      /// Your video, %1$@. Activate to play.
      internal static func videoOwnWithDurationWithoutTimestamp(_ p1: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.video-own-with-duration-without-timestamp", String(describing: p1))
      }
      /// Your video. Activate to play.
      internal static var videoOwnWithoutTimestamp: String { L10n.tr("Localizable", "message.accessibility.video-own-without-timestamp") }
      /// Video, %1$@, from %2$@, sent at %3$@. Activate to play.
      internal static func videoWithDuration(_ p1: Any, _ p2: Any, _ p3: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.video-with-duration", String(describing: p1), String(describing: p2), String(describing: p3))
      }
      /// Video, %1$@, from %2$@. Activate to play.
      internal static func videoWithDurationWithoutTimestamp(_ p1: Any, _ p2: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.video-with-duration-without-timestamp", String(describing: p1), String(describing: p2))
      }
      /// Video from %1$@. Activate to play.
      internal static func videoWithoutTimestamp(_ p1: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.video-without-timestamp", String(describing: p1))
      }
      /// Voice message from %1$@, %2$@, at %3$@. Activate to play.
      internal static func voiceRecording(_ p1: Any, _ p2: Any, _ p3: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.voice-recording", String(describing: p1), String(describing: p2), String(describing: p3))
      }
      /// Your voice message, %1$@, at %2$@. Activate to play.
      internal static func voiceRecordingOwn(_ p1: Any, _ p2: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.voice-recording-own", String(describing: p1), String(describing: p2))
      }
      /// Your voice message, at %1$@. Activate to play.
      internal static func voiceRecordingOwnWithoutDuration(_ p1: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.voice-recording-own-without-duration", String(describing: p1))
      }
      /// Voice message from %1$@, at %2$@. Activate to play.
      internal static func voiceRecordingWithoutDuration(_ p1: Any, _ p2: Any) -> String {
        return L10n.tr("Localizable", "message.accessibility.voice-recording-without-duration", String(describing: p1), String(describing: p2))
      }
      /// You
      internal static var you: String { L10n.tr("Localizable", "message.accessibility.you") }
    }
    internal enum Actions {
      /// Copy Message
      internal static var copy: String { L10n.tr("Localizable", "message.actions.copy") }
      /// Delete Message
      internal static var delete: String { L10n.tr("Localizable", "message.actions.delete") }
      /// Edit Message
      internal static var edit: String { L10n.tr("Localizable", "message.actions.edit") }
      /// Flag Message
      internal static var flag: String { L10n.tr("Localizable", "message.actions.flag") }
      /// Reply
      internal static var inlineReply: String { L10n.tr("Localizable", "message.actions.inline-reply") }
      /// Mark Unread
      internal static var markUnread: String { L10n.tr("Localizable", "message.actions.mark-unread") }
      /// Pin to conversation
      internal static var pin: String { L10n.tr("Localizable", "message.actions.pin") }
      /// Resend
      internal static var resend: String { L10n.tr("Localizable", "message.actions.resend") }
      /// Thread Reply
      internal static var threadReply: String { L10n.tr("Localizable", "message.actions.thread-reply") }
      /// Unpin from conversation
      internal static var unpin: String { L10n.tr("Localizable", "message.actions.unpin") }
      /// Block User
      internal static var userBlock: String { L10n.tr("Localizable", "message.actions.user-block") }
      /// Mute User
      internal static var userMute: String { L10n.tr("Localizable", "message.actions.user-mute") }
      /// Unblock User
      internal static var userUnblock: String { L10n.tr("Localizable", "message.actions.user-unblock") }
      /// Unmute User
      internal static var userUnmute: String { L10n.tr("Localizable", "message.actions.user-unmute") }
      internal enum Delete {
        /// Are you sure you want to permanently delete this message?
        internal static var confirmationMessage: String { L10n.tr("Localizable", "message.actions.delete.confirmation-message") }
        /// Delete Message
        internal static var confirmationTitle: String { L10n.tr("Localizable", "message.actions.delete.confirmation-title") }
        /// You can no longer delete this message
        internal static var windowExpired: String { L10n.tr("Localizable", "message.actions.delete.window-expired") }
      }
      internal enum Edit {
        /// You can no longer edit this message
        internal static var windowExpired: String { L10n.tr("Localizable", "message.actions.edit.window-expired") }
      }
      internal enum Flag {
        /// Do you want to send a copy of this message to a moderator for further investigation?
        internal static var confirmationMessage: String { L10n.tr("Localizable", "message.actions.flag.confirmation-message") }
        /// Flag Message
        internal static var confirmationTitle: String { L10n.tr("Localizable", "message.actions.flag.confirmation-title") }
      }
      internal enum UserBlock {
        /// Are you sure you want to block this user?
        internal static var confirmationMessage: String { L10n.tr("Localizable", "message.actions.user-block.confirmation-message") }
      }
      internal enum UserUnblock {
        /// Are you sure you want to unblock this user?
        internal static var confirmationMessage: String { L10n.tr("Localizable", "message.actions.user-unblock.confirmation-message") }
      }
    }
    internal enum Annotation {
      /// Reminder set
      internal static var reminderSet: String { L10n.tr("Localizable", "message.annotation.reminderSet") }
      /// Replied to a thread
      internal static var repliedToThread: String { L10n.tr("Localizable", "message.annotation.repliedToThread") }
      /// Also sent in channel
      internal static var sentInChannel: String { L10n.tr("Localizable", "message.annotation.sentInChannel") }
      /// Translated
      internal static var translated: String { L10n.tr("Localizable", "message.annotation.translated") }
      /// View
      internal static var view: String { L10n.tr("Localizable", "message.annotation.view") }
    }
    internal enum Attachment {
      /// Attachment %d
      internal static func accessibilityLabel(_ p1: Int) -> String {
        return L10n.tr("Localizable", "message.attachment.accessibility-label", p1)
      }
    }
    internal enum Bounce {
      /// Message was bounced
      internal static var title: String { L10n.tr("Localizable", "message.bounce.title") }
    }
    internal enum Cell {
      /// Edited
      internal static var edited: String { L10n.tr("Localizable", "message.cell.edited") }
      /// Pinned by
      internal static var pinnedBy: String { L10n.tr("Localizable", "message.cell.pinnedBy") }
      /// Pinned by you
      internal static var pinnedByYou: String { L10n.tr("Localizable", "message.cell.pinnedByYou") }
      /// Sent at %@
      internal static func sentAt(_ p1: Any) -> String {
        return L10n.tr("Localizable", "message.cell.sent-at", String(describing: p1))
      }
      /// unknown
      internal static var unknownPin: String { L10n.tr("Localizable", "message.cell.unknownPin") }
    }
    internal enum FileAttachment {
      /// Error occured while previewing the file.
      internal static var errorPreview: String { L10n.tr("Localizable", "message.file-attachment.error-preview") }
    }
    internal enum Gallery {
      /// %d of %d
      internal static func pageCount(_ p1: Int, _ p2: Int) -> String {
        return L10n.tr("Localizable", "message.gallery.pageCount", p1, p2)
      }
      /// Photos
      internal static var photos: String { L10n.tr("Localizable", "message.gallery.photos") }
    }
    internal enum GiphyAttachment {
      /// Giphy
      internal static var accessibilityLabel: String { L10n.tr("Localizable", "message.giphy-attachment.accessibility-label") }
      /// Giphy, %@
      internal static func accessibilityLabelWithTitle(_ p1: Any) -> String {
        return L10n.tr("Localizable", "message.giphy-attachment.accessibility-label-with-title", String(describing: p1))
      }
      /// GIPHY
      internal static var title: String { L10n.tr("Localizable", "message.giphy-attachment.title") }
    }
    internal enum Moderation {
      internal enum Alert {
        /// Cancel
        internal static var cancel: String { L10n.tr("Localizable", "message.moderation.alert.cancel") }
        /// Delete Message
        internal static var delete: String { L10n.tr("Localizable", "message.moderation.alert.delete") }
        /// Edit Message
        internal static var edit: String { L10n.tr("Localizable", "message.moderation.alert.edit") }
        /// Consider how your comment might make others feel and be sure to follow our Community Guidelines.
        internal static var message: String { L10n.tr("Localizable", "message.moderation.alert.message") }
        /// Send Anyway
        internal static var resend: String { L10n.tr("Localizable", "message.moderation.alert.resend") }
        /// Are you sure?
        internal static var title: String { L10n.tr("Localizable", "message.moderation.alert.title") }
      }
    }
    internal enum PlayedReceipt {
      /// Played
      internal static var played: String { L10n.tr("Localizable", "message.played-receipt.played") }
      /// Played by %@
      internal static func playedBy(_ p1: Any) -> String {
        return L10n.tr("Localizable", "message.played-receipt.played-by", String(describing: p1))
      }
    }
    internal enum Polls {
      /// Option %d
      internal static func option(_ p1: Int) -> String {
        return L10n.tr("Localizable", "message.polls.option", p1)
      }
      /// Question
      internal static var question: String { L10n.tr("Localizable", "message.polls.question") }
      /// Anonymous
      internal static var unknownVoteAuthor: String { L10n.tr("Localizable", "message.polls.unknown-vote-author") }
      /// %d vote
      internal static func voteSingular(_ p1: Int) -> String {
        return L10n.tr("Localizable", "message.polls.vote-singular", p1)
      }
      /// %d votes
      internal static func votes(_ p1: Int) -> String {
        return L10n.tr("Localizable", "message.polls.votes", p1)
      }
      /// %d votes total
      internal static func votesTotal(_ p1: Int) -> String {
        return L10n.tr("Localizable", "message.polls.votes-total", p1)
      }
      internal enum Accessibility {
        /// Leading option
        internal static var leadingOption: String { L10n.tr("Localizable", "message.polls.accessibility.leading-option") }
        /// not selected
        internal static var notSelected: String { L10n.tr("Localizable", "message.polls.accessibility.not-selected") }
        /// %1$@, %2$@, %3$@
        internal static func option(_ p1: Any, _ p2: Any, _ p3: Any) -> String {
          return L10n.tr("Localizable", "message.polls.accessibility.option", String(describing: p1), String(describing: p2), String(describing: p3))
        }
        /// Option %1$d of %2$d
        internal static func optionPosition(_ p1: Int, _ p2: Int) -> String {
          return L10n.tr("Localizable", "message.polls.accessibility.option-position", p1, p2)
        }
        /// Poll: %1$@. %2$@. %3$d options
        internal static func pollHeader(_ p1: Any, _ p2: Any, _ p3: Int) -> String {
          return L10n.tr("Localizable", "message.polls.accessibility.poll-header", String(describing: p1), String(describing: p2), p3)
        }
        /// selected
        internal static var selected: String { L10n.tr("Localizable", "message.polls.accessibility.selected") }
        /// %1$@, voted %2$@
        internal static func voter(_ p1: Any, _ p2: Any) -> String {
          return L10n.tr("Localizable", "message.polls.accessibility.voter", String(describing: p1), String(describing: p2))
        }
        /// %d votes including yours
        internal static func votesIncludingYours(_ p1: Int) -> String {
          return L10n.tr("Localizable", "message.polls.accessibility.votes-including-yours", p1)
        }
      }
      internal enum Button {
        /// Add a Comment
        internal static var addComment: String { L10n.tr("Localizable", "message.polls.button.addComment") }
        /// End Poll
        internal static var endVote: String { L10n.tr("Localizable", "message.polls.button.endVote") }
        /// See %d More Options
        internal static func seeMoreOptions(_ p1: Int) -> String {
          return L10n.tr("Localizable", "message.polls.button.seeMoreOptions", p1)
        }
        /// View all
        internal static var showAll: String { L10n.tr("Localizable", "message.polls.button.show-all") }
        /// Suggest an Option
        internal static var suggestAnOption: String { L10n.tr("Localizable", "message.polls.button.suggestAnOption") }
        /// Update Your Comment
        internal static var updateComment: String { L10n.tr("Localizable", "message.polls.button.updateComment") }
        /// Plural format key: "%#@comments@"
        internal static func viewNumberOfComments(_ p1: Int) -> String {
          return L10n.tr("Localizable", "message.polls.button.view-number-of-comments", p1)
        }
        /// View Results
        internal static var viewResults: String { L10n.tr("Localizable", "message.polls.button.viewResults") }
      }
      internal enum Date {
        /// %@ at %@
        internal static func dayAtTime(_ p1: Any, _ p2: Any) -> String {
          return L10n.tr("Localizable", "message.polls.date.day-at-time", String(describing: p1), String(describing: p2))
        }
      }
      internal enum Snackbar {
        /// Poll ended
        internal static var pollEnded: String { L10n.tr("Localizable", "message.polls.snackbar.poll-ended") }
      }
      internal enum Subtitle {
        /// Select one
        internal static var selectOne: String { L10n.tr("Localizable", "message.polls.subtitle.selectOne") }
        /// Select one or more
        internal static var selectOneOrMore: String { L10n.tr("Localizable", "message.polls.subtitle.selectOneOrMore") }
        /// Select up to %d
        internal static func selectUpTo(_ p1: Int) -> String {
          return L10n.tr("Localizable", "message.polls.subtitle.selectUpTo", p1)
        }
        /// Vote ended
        internal static var voteEnded: String { L10n.tr("Localizable", "message.polls.subtitle.voteEnded") }
      }
      internal enum Toolbar {
        /// Poll Comments
        internal static var commentsTitle: String { L10n.tr("Localizable", "message.polls.toolbar.comments-title") }
        /// Poll Options
        internal static var optionsTitle: String { L10n.tr("Localizable", "message.polls.toolbar.options-title") }
        /// Poll Results
        internal static var resultsTitle: String { L10n.tr("Localizable", "message.polls.toolbar.results-title") }
      }
    }
    internal enum Preview {
      /// Draft
      internal static var draft: String { L10n.tr("Localizable", "message.preview.draft") }
    }
    internal enum Reactions {
      /// You
      internal static var currentUser: String { L10n.tr("Localizable", "message.reactions.currentUser") }
      /// More reactions
      internal static var more: String { L10n.tr("Localizable", "message.reactions.more") }
      /// Tap to remove
      internal static var tapToRemove: String { L10n.tr("Localizable", "message.reactions.tap-to-remove") }
    }
    internal enum ReadStatus {
      /// Seen by no one
      internal static var seenByNoOne: String { L10n.tr("Localizable", "message.read-status.seen-by-no-one") }
      /// Seen by others
      internal static var seenByOthers: String { L10n.tr("Localizable", "message.read-status.seen-by-others") }
    }
    internal enum Search {
      /// Cancel
      internal static var cancel: String { L10n.tr("Localizable", "message.search.cancel") }
      /// Plural format key: "%#@results@"
      internal static func numberOfResults(_ p1: Int) -> String {
        return L10n.tr("Localizable", "message.search.number-of-results", p1)
      }
      /// Search
      internal static var title: String { L10n.tr("Localizable", "message.search.title") }
    }
    internal enum Sending {
      /// Retry upload
      internal static var attachmentRetryUpload: String { L10n.tr("Localizable", "message.sending.attachment-retry-upload") }
      /// Upload failed
      internal static var attachmentUploadFailed: String { L10n.tr("Localizable", "message.sending.attachment-upload-failed") }
      /// UPLOADING FAILED
      internal static var attachmentUploadingFailed: String { L10n.tr("Localizable", "message.sending.attachment-uploading-failed") }
    }
    internal enum Threads {
      /// Plural format key: "%#@replies@"
      internal static func count(_ p1: Int) -> String {
        return L10n.tr("Localizable", "message.threads.count", p1)
      }
      /// Thread Replies
      internal static var replies: String { L10n.tr("Localizable", "message.threads.replies") }
      /// Thread Reply
      internal static var reply: String { L10n.tr("Localizable", "message.threads.reply") }
      /// with %@
      internal static func replyWith(_ p1: Any) -> String {
        return L10n.tr("Localizable", "message.threads.replyWith", String(describing: p1))
      }
      /// with messages
      internal static var subtitle: String { L10n.tr("Localizable", "message.threads.subtitle") }
    }
    internal enum Title {
      /// %d members, %d online
      internal static func group(_ p1: Int, _ p2: Int) -> String {
        return L10n.tr("Localizable", "message.title.group", p1, p2)
      }
      /// Offline
      internal static var offline: String { L10n.tr("Localizable", "message.title.offline") }
      /// Online
      internal static var online: String { L10n.tr("Localizable", "message.title.online") }
    }
    internal enum Unread {
      /// Plural format key: "%#@unread@"
      internal static func count(_ p1: Int) -> String {
        return L10n.tr("Localizable", "message.unread.count", p1)
      }
    }
    internal enum VoiceRecording {
      internal enum Transcript {
        /// Transcribed in %@
        internal static func languages(_ p1: Any) -> String {
          return L10n.tr("Localizable", "message.voice-recording.transcript.languages", String(describing: p1))
        }
        /// No speech detected
        internal static var noSpeech: String { L10n.tr("Localizable", "message.voice-recording.transcript.no-speech") }
        /// Transcript
        internal static var title: String { L10n.tr("Localizable", "message.voice-recording.transcript.title") }
        /// Transcribe
        internal static var transcribe: String { L10n.tr("Localizable", "message.voice-recording.transcript.transcribe") }
        /// Transcribing…
        internal static var transcribing: String { L10n.tr("Localizable", "message.voice-recording.transcript.transcribing") }
        /// Transcript unavailable
        internal static var unavailable: String { L10n.tr("Localizable", "message.voice-recording.transcript.unavailable") }
        /// View full transcript
        internal static var viewFull: String { L10n.tr("Localizable", "message.voice-recording.transcript.view-full") }
      }
    }
  }

  internal enum MessageList {
    /// Plural format key: "%#@messages@"
    internal static func newMessages(_ p1: Int) -> String {
      return L10n.tr("Localizable", "messageList.newMessages", p1)
    }
    internal enum TypingIndicator {
      /// Someone is typing
      internal static var typingUnknown: String { L10n.tr("Localizable", "messageList.typingIndicator.typing-unknown") }
      /// Plural format key: "%1$@%2$#@typing@"
      internal static func users(_ p1: Any, _ p2: Int) -> String {
        return L10n.tr("Localizable", "messageList.typingIndicator.users", String(describing: p1), p2)
      }
    }
  }

  internal enum Polls {
    internal enum Date {
      /// %dd ago
      internal static func daysAgo(_ p1: Int) -> String {
        return L10n.tr("Localizable", "polls.date.days-ago", p1)
      }
      /// %dw ago
      internal static func weeksAgo(_ p1: Int) -> String {
        return L10n.tr("Localizable", "polls.date.weeks-ago", p1)
      }
    }
  }

  internal enum Reaction {
    internal enum Authors {
      /// Plural format key: "%#@reactions@"
      internal static func numberOfReactions(_ p1: Int) -> String {
        return L10n.tr("Localizable", "reaction.authors.number-of-reactions", p1)
      }
    }
  }

  internal enum Recording {
    internal enum Presentation {
      /// Plural format key: "%#@recording@"
      internal static func name(_ p1: Int) -> String {
        return L10n.tr("Localizable", "recording.presentation.name", p1)
      }
    }
  }

  internal enum ScheduledMessages {
    /// Scheduled messages
    internal static var title: String { L10n.tr("Localizable", "scheduled-messages.title") }
    internal enum Actions {
      /// Copy text
      internal static var copyText: String { L10n.tr("Localizable", "scheduled-messages.actions.copy-text") }
      /// Edit message
      internal static var edit: String { L10n.tr("Localizable", "scheduled-messages.actions.edit") }
      /// Reschedule
      internal static var reschedule: String { L10n.tr("Localizable", "scheduled-messages.actions.reschedule") }
      /// Send now
      internal static var sendNow: String { L10n.tr("Localizable", "scheduled-messages.actions.send-now") }
    }
    internal enum Date {
      /// %@ at %@
      internal static func dayAtTime(_ p1: Any, _ p2: Any) -> String {
        return L10n.tr("Localizable", "scheduled-messages.date.day-at-time", String(describing: p1), String(describing: p2))
      }
    }
    internal enum DeleteConfirmation {
      /// This message to %@ won't be sent. This can't be undone.
      internal static func message(_ p1: Any) -> String {
        return L10n.tr("Localizable", "scheduled-messages.delete-confirmation.message", String(describing: p1))
      }
      /// Delete scheduled message?
      internal static var title: String { L10n.tr("Localizable", "scheduled-messages.delete-confirmation.title") }
    }
    internal enum Error {
      /// Couldn't load scheduled messages
      internal static var message: String { L10n.tr("Localizable", "scheduled-messages.error.message") }
      /// Try again
      internal static var retry: String { L10n.tr("Localizable", "scheduled-messages.error.retry") }
    }
    internal enum Failure {
      /// Couldn't upload attachment
      internal static var attachmentUploadFailed: String { L10n.tr("Localizable", "scheduled-messages.failure.attachment-upload-failed") }
      /// You can't send messages in this channel.
      internal static var banned: String { L10n.tr("Localizable", "scheduled-messages.failure.banned") }
      /// This channel was deleted
      internal static var channelDeleted: String { L10n.tr("Localizable", "scheduled-messages.failure.channel-deleted") }
      /// This channel is frozen.
      internal static var channelFrozen: String { L10n.tr("Localizable", "scheduled-messages.failure.channel-frozen") }
      /// You've reached the limit of scheduled messages in this channel.
      internal static var channelLimit: String { L10n.tr("Localizable", "scheduled-messages.failure.channel-limit") }
      /// Commands can't be scheduled
      internal static var command: String { L10n.tr("Localizable", "scheduled-messages.failure.command") }
      /// Not sent: the service was delayed.
      internal static var expired: String { L10n.tr("Localizable", "scheduled-messages.failure.expired") }
      /// Something went wrong. Try again
      internal static var generic: String { L10n.tr("Localizable", "scheduled-messages.failure.generic") }
      /// Rejected by the app.
      internal static var hookRejected: String { L10n.tr("Localizable", "scheduled-messages.failure.hook-rejected") }
      /// The message no longer meets the app's limits. Edit it.
      internal static var invalidMessage: String { L10n.tr("Localizable", "scheduled-messages.failure.invalid-message") }
      /// Blocked by moderation.
      internal static var moderationBlocked: String { L10n.tr("Localizable", "scheduled-messages.failure.moderation-blocked") }
      /// You're no longer allowed to post here.
      internal static var noPermission: String { L10n.tr("Localizable", "scheduled-messages.failure.no-permission") }
      /// This channel now needs approval. Schedule it again.
      internal static var pendingNotSupported: String { L10n.tr("Localizable", "scheduled-messages.failure.pending-not-supported") }
      /// The quoted message was deleted
      internal static var quoteDeleted: String { L10n.tr("Localizable", "scheduled-messages.failure.quote-deleted") }
      /// Couldn't send. Try again
      internal static var requestFailed: String { L10n.tr("Localizable", "scheduled-messages.failure.request-failed") }
      /// That's further ahead than your app allows
      internal static var tooFar: String { L10n.tr("Localizable", "scheduled-messages.failure.too-far") }
      /// Pick a later time
      internal static var tooSoon: String { L10n.tr("Localizable", "scheduled-messages.failure.too-soon") }
      /// You've reached your limit of scheduled messages.
      internal static var userLimit: String { L10n.tr("Localizable", "scheduled-messages.failure.user-limit") }
    }
    internal enum Item {
      /// Reply to %1$@: %2$@
      internal static func replyTo(_ p1: Any, _ p2: Any) -> String {
        return L10n.tr("Localizable", "scheduled-messages.item.reply-to", String(describing: p1), String(describing: p2))
      }
      /// Send %@
      internal static func sendAt(_ p1: Any) -> String {
        return L10n.tr("Localizable", "scheduled-messages.item.send-at", String(describing: p1))
      }
      /// Sending…
      internal static var sending: String { L10n.tr("Localizable", "scheduled-messages.item.sending") }
      /// Thread reply: %@
      internal static func threadReply(_ p1: Any) -> String {
        return L10n.tr("Localizable", "scheduled-messages.item.thread-reply", String(describing: p1))
      }
      /// Uploading…
      internal static var uploading: String { L10n.tr("Localizable", "scheduled-messages.item.uploading") }
    }
    internal enum NoContent {
      /// Long press the send button in a channel to schedule a message.
      internal static var message: String { L10n.tr("Localizable", "scheduled-messages.no-content.message") }
      /// No scheduled messages
      internal static var title: String { L10n.tr("Localizable", "scheduled-messages.no-content.title") }
    }
    internal enum Reschedule {
      /// Reschedule message
      internal static var title: String { L10n.tr("Localizable", "scheduled-messages.reschedule.title") }
    }
    internal enum Snackbar {
      /// Can't send now. The quote was deleted.
      internal static var quoteDeleted: String { L10n.tr("Localizable", "scheduled-messages.snackbar.quote-deleted") }
      /// Scheduled message saved
      internal static var saved: String { L10n.tr("Localizable", "scheduled-messages.snackbar.saved") }
      /// Scheduled message sent
      internal static var sent: String { L10n.tr("Localizable", "scheduled-messages.snackbar.sent") }
      /// Still sending. Try again in a moment.
      internal static var stillSending: String { L10n.tr("Localizable", "scheduled-messages.snackbar.still-sending") }
    }
  }

  internal enum Thread {
    /// %d new threads
    internal static func newThreads(_ p1: Int) -> String {
      return L10n.tr("Localizable", "thread.new-threads", p1)
    }
    /// Threads
    internal static var title: String { L10n.tr("Localizable", "thread.title") }
    internal enum Error {
      /// Couldn't load new threads. Tap to retry.
      internal static var message: String { L10n.tr("Localizable", "thread.error.message") }
    }
    internal enum Item {
      /// replied to: %@
      internal static func repliedTo(_ p1: Any) -> String {
        return L10n.tr("Localizable", "thread.item.replied-to", String(describing: p1))
      }
      /// replies
      internal static var replies: String { L10n.tr("Localizable", "thread.item.replies") }
      /// reply
      internal static var reply: String { L10n.tr("Localizable", "thread.item.reply") }
    }
    internal enum NoContent {
      /// No threads here yet...
      internal static var message: String { L10n.tr("Localizable", "thread.no-content.message") }
    }
  }

  internal enum UnifiedSearch {
    internal enum Channel {
      /// Direct message
      internal static var directMessage: String { L10n.tr("Localizable", "unified-search.channel.direct-message") }
      /// Plural format key: "%#@members@"
      internal static func members(_ p1: Int) -> String {
        return L10n.tr("Localizable", "unified-search.channel.members", p1)
      }
    }
    internal enum Empty {
      /// Start typing to search
      internal static var message: String { L10n.tr("Localizable", "unified-search.empty.message") }
    }
    internal enum Error {
      /// Something went wrong. Please try again.
      internal static var message: String { L10n.tr("Localizable", "unified-search.error.message") }
      /// Try again
      internal static var retry: String { L10n.tr("Localizable", "unified-search.error.retry") }
      /// Couldn't load results
      internal static var title: String { L10n.tr("Localizable", "unified-search.error.title") }
    }
    internal enum LimitNotice {
      /// Searches can be up to %d characters
      internal static func title(_ p1: Int) -> String {
        return L10n.tr("Localizable", "unified-search.limit-notice.title", p1)
      }
    }
    internal enum LoadMore {
      /// Error loading more
      internal static var error: String { L10n.tr("Localizable", "unified-search.load-more.error") }
      /// Loading more results
      internal static var loading: String { L10n.tr("Localizable", "unified-search.load-more.loading") }
    }
    internal enum NoResults {
      /// Check the spelling or try a different name.
      internal static var message: String { L10n.tr("Localizable", "unified-search.no-results.message") }
      /// No results for "%@"
      internal static func title(_ p1: Any) -> String {
        return L10n.tr("Localizable", "unified-search.no-results.title", String(describing: p1))
      }
    }
    internal enum Open {
      /// Couldn't open
      internal static var error: String { L10n.tr("Localizable", "unified-search.open.error") }
      /// Opening…
      internal static var loading: String { L10n.tr("Localizable", "unified-search.open.loading") }
    }
    internal enum SearchBar {
      /// Clear search
      internal static var clear: String { L10n.tr("Localizable", "unified-search.search-bar.clear") }
    }
    internal enum Section {
      /// See all
      internal static var seeAll: String { L10n.tr("Localizable", "unified-search.section.see-all") }
      internal enum Channels {
        /// Channels
        internal static var title: String { L10n.tr("Localizable", "unified-search.section.channels.title") }
        internal enum Error {
          /// Couldn't load channels
          internal static var title: String { L10n.tr("Localizable", "unified-search.section.channels.error.title") }
        }
      }
      internal enum Error {
        /// Your other results are still available.
        internal static var message: String { L10n.tr("Localizable", "unified-search.section.error.message") }
      }
      internal enum Messages {
        /// Messages
        internal static var title: String { L10n.tr("Localizable", "unified-search.section.messages.title") }
        internal enum Error {
          /// Couldn't load messages
          internal static var title: String { L10n.tr("Localizable", "unified-search.section.messages.error.title") }
        }
      }
      internal enum SeeAll {
        /// See all, %@
        internal static func accessibilityLabel(_ p1: Any) -> String {
          return L10n.tr("Localizable", "unified-search.section.see-all.accessibility-label", String(describing: p1))
        }
      }
      internal enum Users {
        /// People
        internal static var title: String { L10n.tr("Localizable", "unified-search.section.users.title") }
        internal enum Error {
          /// Couldn't load people
          internal static var title: String { L10n.tr("Localizable", "unified-search.section.users.error.title") }
        }
      }
    }
    internal enum SeeAll {
      /// Back to search results
      internal static var back: String { L10n.tr("Localizable", "unified-search.see-all.back") }
      /// Results for "%@"
      internal static func subtitle(_ p1: Any) -> String {
        return L10n.tr("Localizable", "unified-search.see-all.subtitle", String(describing: p1))
      }
    }
  }
}

// MARK: - Implementation Details

extension L10n {

  private static func tr(_ table: String, _ key: String, _ args: CVarArg...) -> String {
     let format = StreamConcurrency.onMain { Appearance.default.localizationProvider(key, table) }
     return String(format: format, locale: Locale.current, arguments: args)
  }
}

private final class BundleToken {
  static let bundle: Bundle = .streamChatUI
}
