unit testreader;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testutils, testregistry, testdecorator, basetag;


Var TEST_PATH:String;
var Tags: TTagReader;


type
  { TReaderTestSetup }

  TReaderTestSetup = class(TTestSetup)
  protected
    function GetFileName: string; virtual;
    function GetClass: TTagReaderClass; virtual;
    procedure OneTimeSetup; override;
    procedure OneTimeTearDown; override;
  end;

  { TAudioFileTest }

  TAudioFileTest = class(TTestCase)
    Published
      Procedure TestDuration;

  end;

  TReaderTest = class(TAudioFileTest)
  published
    procedure TestTitle;
    procedure TestArtist;
    Procedure TestAlbum;
    procedure TestYear;
    procedure TestGenre;
    Procedure TestComment;
    procedure TestUpdateable;
    procedure TestSaveToFile;
    procedure TestUpdateFile;
    procedure TestSaveSameFileDoesNotTruncate;
  end;


implementation

procedure CopyFileBytes(const Src, Dst: string);
var
  S, D: TFileStream;
begin
  S := TFileStream.Create(Src, fmOpenRead or fmShareDenyNone);
  try
    D := TFileStream.Create(Dst, fmCreate or fmOpenReadWrite or fmShareDenyNone);
    try
      if S.Size > 0 then
        D.CopyFrom(S, S.Size);
    finally
      D.Free;
    end;
  finally
    S.Free;
  end;
end;

{ TReaderTestSetup }

function TReaderTestSetup.GetFileName: string;
begin
  Result := '';
end;

function TReaderTestSetup.GetClass: TTagReaderClass;
begin
  Result := TTagReader;
end;

procedure TReaderTestSetup.OneTimeSetup;
begin
  Tags := GetClass.Create(GetFileName);
end;

procedure TReaderTestSetup.OneTimeTearDown;
begin
  Tags.Free;
end;

{ TAudioFileTest }

procedure TAudioFileTest.TestDuration;
begin
  // need better handling, just to avoid really wrong calculation
  AssertEquals(4, trunc(Tags.Duration/1000));
end;

procedure TReaderTest.TestTitle;
begin
  AssertEquals('° sample-track °',Tags.GetCommonTags.Title);
end;

procedure TReaderTest.TestArtist;
begin
  AssertEquals('à Artist à',Tags.GetCommonTags.Artist);
end;

procedure TReaderTest.TestAlbum;
begin
  AssertEquals('é Album è',Tags.GetCommonTags.Album);
end;

procedure TReaderTest.TestYear;
begin
  AssertEquals('2025',Tags.GetCommonTags.Year);
end;

procedure TReaderTest.TestGenre;
begin
  AssertEquals('Classical',tags.GetCommonTags.Genre);
end;

procedure TReaderTest.TestComment;
begin
  AssertEquals('à Commento ò',Tags.GetCommonTags.Comment);
end;

procedure TReaderTest.TestUpdateable;
begin
  AssertTrue(Tags.isUpdateable);
end;

procedure TReaderTest.TestSaveToFile;
var
  Ext, SrcCopy, OutCopy: string;
  Writer, Reloaded: TTagReader;
  Edited, ReadBack: TCommonTags;
begin
  Ext := ExtractFileExt(Tags.FileName);
  SrcCopy := GetTempFileName('', 'ovotag_src_') + Ext;
  OutCopy := GetTempFileName('', 'ovotag_out_') + Ext;
  Writer := nil;
  Reloaded := nil;
  try
    CopyFileBytes(Tags.FileName, SrcCopy);
    Writer := TTagReaderClass(Tags.ClassType).Create(SrcCopy);
    AssertTrue(Writer.isUpdateable);

    Edited := Writer.GetCommonTags;
    Edited.Title := 'Written ° Title';
    Edited.Artist := 'Written à Artist';
    Edited.Album := 'Written è Album';
    Edited.AlbumArtist := 'Written AlbumArtist';
    Edited.Year := '2026';
    Edited.Genre := 'Jazz';
    Edited.Comment := 'Written Comment ò';
    Edited.Track := 7;
    Edited.TrackString := '7';

    Writer.SetCommonTags(Edited);
    AssertTrue(Writer.SaveToFile(OutCopy));
    AssertTrue(FileExists(OutCopy));

    Reloaded := TTagReaderClass(Tags.ClassType).Create(OutCopy);
    ReadBack := Reloaded.GetCommonTags;
    AssertEquals('Written ° Title', ReadBack.Title);
    AssertEquals('Written à Artist', ReadBack.Artist);
    AssertEquals('Written è Album', ReadBack.Album);
    AssertEquals('Written AlbumArtist', ReadBack.AlbumArtist);
    AssertEquals('2026', ReadBack.Year);
    AssertEquals('Jazz', ReadBack.Genre);
    AssertEquals('Written Comment ò', ReadBack.Comment);
    AssertEquals(7, ReadBack.Track);
    AssertEquals(trunc(Tags.Duration / 1000), trunc(Reloaded.Duration / 1000));
  finally
    Reloaded.Free;
    Writer.Free;
    if FileExists(SrcCopy) then DeleteFile(SrcCopy);
    if FileExists(OutCopy) then DeleteFile(OutCopy);
  end;
end;

procedure TReaderTest.TestUpdateFile;
var
  Ext, WorkCopy, StrayTmp: string;
  Writer, Reloaded: TTagReader;
  Edited, ReadBack: TCommonTags;
begin
  Ext := ExtractFileExt(Tags.FileName);
  WorkCopy := GetTempFileName('', 'ovotag_upd_') + Ext;
  StrayTmp := ChangeFileExt(WorkCopy, '.~.' + Ext);
  Writer := nil;
  Reloaded := nil;
  try
    CopyFileBytes(Tags.FileName, WorkCopy);
    Writer := TTagReaderClass(Tags.ClassType).Create(WorkCopy);
    AssertTrue(Writer.isUpdateable);

    Edited := Writer.GetCommonTags;
    Edited.Title := 'Updated ° Title';
    Edited.Artist := 'Updated à Artist';
    Edited.Album := 'Updated è Album';
    Edited.AlbumArtist := 'Updated AlbumArtist';
    Edited.Year := '2027';
    Edited.Genre := 'Rock';
    Edited.Comment := 'Updated Comment ì';
    Edited.Track := 5;
    Edited.TrackString := '5';

    Writer.SetCommonTags(Edited);
    AssertTrue(Writer.UpdateFile);
    FreeAndNil(Writer);

    Reloaded := TTagReaderClass(Tags.ClassType).Create(WorkCopy);
    ReadBack := Reloaded.GetCommonTags;
    AssertEquals('Updated ° Title', ReadBack.Title);
    AssertEquals('Updated à Artist', ReadBack.Artist);
    AssertEquals('Updated è Album', ReadBack.Album);
    AssertEquals('Updated AlbumArtist', ReadBack.AlbumArtist);
    AssertEquals('2027', ReadBack.Year);
    AssertEquals('Rock', ReadBack.Genre);
    AssertEquals('Updated Comment ì', ReadBack.Comment);
    AssertEquals(5, ReadBack.Track);
    AssertEquals(trunc(Tags.Duration / 1000), trunc(Reloaded.Duration / 1000));
  finally
    Reloaded.Free;
    Writer.Free;
    if FileExists(WorkCopy) then DeleteFile(WorkCopy);
    if FileExists(StrayTmp) then DeleteFile(StrayTmp);
  end;
end;

procedure TReaderTest.TestSaveSameFileDoesNotTruncate;
var
  Ext, WorkCopy, StrayTmp, BackupFile: string;
  Writer, Reloaded: TTagReader;
  Edited, ReadBack: TCommonTags;
begin
  Ext := ExtractFileExt(Tags.FileName);
  WorkCopy := GetTempFileName('', 'ovotag_same_') + Ext;
  StrayTmp := ChangeFileExt(WorkCopy, '.~.' + Ext);
  BackupFile := WorkCopy + '.~bak';
  Writer := nil;
  Reloaded := nil;
  try
    CopyFileBytes(Tags.FileName, WorkCopy);
    Writer := TTagReaderClass(Tags.ClassType).Create(WorkCopy);
    AssertTrue(Writer.isUpdateable);

    Edited := Writer.GetCommonTags;
    Edited.Title := 'SameFile ° Title With Longer Text To Force Rewrite';
    Edited.Artist := 'SameFile à Artist';
    Edited.Album := 'SameFile è Album';
    Edited.Year := '2028';
    Edited.Genre := 'Electronic';
    Edited.Comment := 'SameFile Comment ò';

    Writer.SetCommonTags(Edited);
    AssertTrue(Writer.SaveToFile(WorkCopy));
    FreeAndNil(Writer);

    AssertFalse(FileExists(StrayTmp));
    AssertFalse(FileExists(BackupFile));

    Reloaded := TTagReaderClass(Tags.ClassType).Create(WorkCopy);
    ReadBack := Reloaded.GetCommonTags;
    AssertEquals('SameFile ° Title With Longer Text To Force Rewrite', ReadBack.Title);
    AssertEquals('SameFile à Artist', ReadBack.Artist);
    AssertEquals('SameFile è Album', ReadBack.Album);
    AssertEquals('2028', ReadBack.Year);
    AssertEquals('Electronic', ReadBack.Genre);
    AssertEquals('SameFile Comment ò', ReadBack.Comment);
    AssertEquals(trunc(Tags.Duration / 1000), trunc(Reloaded.Duration / 1000));
  finally
    Reloaded.Free;
    Writer.Free;
    if FileExists(WorkCopy) then DeleteFile(WorkCopy);
    if FileExists(StrayTmp) then DeleteFile(StrayTmp);
    if FileExists(BackupFile) then DeleteFile(BackupFile);
  end;
end;

initialization
 TEST_PATH := IncludeTrailingPathDelimiter(GetEnvironmentVariable('GITHUB_WORKSPACE')) +'examples'+PathDelim+'demosound'+PathDelim;

end.
