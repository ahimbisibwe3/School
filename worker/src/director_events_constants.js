export const REQUEST_BODY_LIMIT = 2000;

export const PROPOSAL_ID_PATTERN = /^[A-Za-z0-9_-]{1,128}$/;

// Key events about the Principal and the Directors' leadership that the other
// Directors hear about. The Worker reads the record itself, so a caller cannot
// announce something that has not happened.
export const TERMINATION_EVENTS = {
  termination_proposed: {
    title: 'Principal termination proposed',
    body: (who) => `${who} proposed terminating the Principal. ` +
      'Open CONFIGSCH to review it and approve.',
    holds: (proposal, caller) =>
      proposal.state === 'open' && proposal.createdBy === caller.uid,
  },
  termination_approved: {
    title: 'Principal termination approved',
    body: (who) => `${who} approved terminating the Principal.`,
    holds: (proposal, caller) =>
      proposal.state === 'open' &&
      Array.isArray(proposal.approvals) &&
      proposal.approvals.includes(caller.uid),
  },
  termination_cancelled: {
    title: 'Principal termination cancelled',
    body: (who) => `${who} cancelled the proposal to terminate the Principal.`,
    holds: (proposal, caller) =>
      proposal.state === 'cancelled' && caller.leading === true,
  },
  termination_executed: {
    title: 'Principal terminated',
    body: (who) => `${who} terminated the Principal and appointed a replacement.`,
    holds: (proposal, caller) =>
      proposal.state === 'executed' && caller.leading === true,
  },
};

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
