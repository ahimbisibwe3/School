// Part of director_events_constants.js: split out so each file stays short. director_events_constants.js re-exports it.

export const REPLACEMENT_EVENTS = {
  replacement_proposed: {
    title: 'New Leading Director proposed',
    body: (who) => `${who} proposed replacing the Leading Director. ` +
      'Open CONFIGSCH to review it.',
    holds: (proposal, caller) =>
      proposal.state === 'open' && proposal.createdBy === caller.uid,
  },
  replacement_approved: {
    title: 'Leader replacement approved',
    body: (who) => `${who} approved replacing the Leading Director.`,
    holds: (proposal, caller) =>
      proposal.state === 'open' &&
      Array.isArray(proposal.approvals) &&
      proposal.approvals.includes(caller.uid),
  },
  replacement_cancelled: {
    title: 'Leader replacement cancelled',
    body: (who) => `${who} cancelled the proposal to replace the Leading Director.`,
    holds: (proposal, caller) =>
      proposal.state === 'cancelled' &&
      (proposal.createdBy === caller.uid || proposal.leaderUid === caller.uid),
  },
  replacement_executed: {
    title: 'Leading Director replaced',
    body: (who) => `${who} completed the replacement of the Leading Director.`,
    holds: (proposal, caller) =>
      proposal.state === 'executed' &&
      Array.isArray(proposal.approvals) &&
      proposal.approvals.includes(caller.uid),
  },
};
