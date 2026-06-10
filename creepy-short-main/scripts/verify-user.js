db.users.updateOne(
  { email: 'sapour300@instmail.uk' },
  { $set: { verified: true, status: 'active' }, $unset: { authentication: '' } },
);
const user = db.users.findOne(
  { email: 'sapour300@instmail.uk' },
  { email: 1, verified: 1, status: 1, name: 1 },
);
printjson(user);
