unit fmain;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Contnrs, LazFileUtils, LazUTF8, Forms, Controls, Graphics,
  Dialogs, StdCtrls, ExtCtrls, ComCtrls, Menus, LCLType,
  AudioTag, basetag, CommonFunctions, ID3v1Genres, fframeedit;

type

  TNodeKind = (nkFolder, nkFile);

  TFileEntry = class
  public
    Kind: TNodeKind;
    FullPath: string;
    Populated: boolean;
    Reader: TTagReader;
    Dirty: boolean;
    destructor Destroy; override;
  end;

  { TfmMain }

  TfmMain = class(TForm)
    btnAddFrame: TButton;
    btnApplyCommon: TButton;
    btnClearCommon: TButton;
    btnClearFilter: TButton;
    btnEditFrame: TButton;
    btnExportCover: TButton;
    btnFromFilename: TButton;
    btnNextCover: TButton;
    btnOpenFolder: TButton;
    btnPrevCover: TButton;
    btnRefresh: TButton;
    btnRemoveFrame: TButton;
    btnRevert: TButton;
    btnSave: TButton;
    btnSaveAll: TButton;
    btnToFilename: TButton;
    btnUpFolder: TButton;
    cbAlbum: TCheckBox;
    cbAlbumArtist: TCheckBox;
    cbArtist: TCheckBox;
    cbComment: TCheckBox;
    cbGenre: TCheckBox;
    cbTitle: TCheckBox;
    cbTrack: TCheckBox;
    cbYear: TCheckBox;
    cmbGenre: TComboBox;
    cmbPattern: TComboBox;
    edAlbum: TEdit;
    edAlbumArtist: TEdit;
    edArtist: TEdit;
    edFilter: TEdit;
    edFolder: TEdit;
    edTitle: TEdit;
    edTrack: TEdit;
    edYear: TEdit;
    gbCommon: TGroupBox;
    gbCover: TGroupBox;
    gbFileInfo: TGroupBox;
    gbFrames: TGroupBox;
    imgCover: TImage;
    lblCoverInfo: TLabel;
    lblFileInfo: TLabel;
    lblFilter: TLabel;
    lblMediaInfo: TLabel;
    lblPattern: TLabel;
    lblTreeSummary: TLabel;
    lvFrames: TListView;
    MainMenu1: TMainMenu;
    meComment: TMemo;
    miAddFrame: TMenuItem;
    miEditFrame: TMenuItem;
    miFromFilename: TMenuItem;
    miOpenFolder: TMenuItem;
    miQuit: TMenuItem;
    miRefresh: TMenuItem;
    miRemoveFrame: TMenuItem;
    miRevert: TMenuItem;
    miSave: TMenuItem;
    miSaveAll: TMenuItem;
    miSep1: TMenuItem;
    miSep2: TMenuItem;
    miSep3: TMenuItem;
    miToFilename: TMenuItem;
    mnuEdit: TMenuItem;
    mnuFile: TMenuItem;
    pnlBottom: TPanel;
    pnlCommonActions: TPanel;
    pnlCoverBottom: TPanel;
    pnlFilter: TPanel;
    pnlFrameButtons: TPanel;
    pnlLeft: TPanel;
    pnlRight: TPanel;
    pnlToolbar: TPanel;
    pnlTreeBottom: TPanel;
    SaveDialog1: TSaveDialog;
    SelectDirectoryDialog1: TSelectDirectoryDialog;
    splCover: TSplitter;
    splMain: TSplitter;
    splRight: TSplitter;
    StatusBar1: TStatusBar;
    tvFiles: TTreeView;
    procedure actOpenFolderExecute(Sender: TObject);
    procedure actRefreshExecute(Sender: TObject);
    procedure actRevertExecute(Sender: TObject);
    procedure actSaveAllExecute(Sender: TObject);
    procedure actSaveExecute(Sender: TObject);
    procedure btnAddFrameClick(Sender: TObject);
    procedure btnApplyCommonClick(Sender: TObject);
    procedure btnClearCommonClick(Sender: TObject);
    procedure btnClearFilterClick(Sender: TObject);
    procedure btnEditFrameClick(Sender: TObject);
    procedure btnExportCoverClick(Sender: TObject);
    procedure btnFromFilenameClick(Sender: TObject);
    procedure btnNextCoverClick(Sender: TObject);
    procedure btnPrevCoverClick(Sender: TObject);
    procedure btnRemoveFrameClick(Sender: TObject);
    procedure btnToFilenameClick(Sender: TObject);
    procedure btnUpFolderClick(Sender: TObject);
    procedure CommonFieldChange(Sender: TObject);
    procedure edFilterChange(Sender: TObject);
    procedure edFolderKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure lvFramesDblClick(Sender: TObject);
    procedure lvFramesKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure lvFramesSelectItem(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure miQuitClick(Sender: TObject);
    procedure tvFilesExpanding(Sender: TObject; Node: TTreeNode; var AllowExpansion: Boolean);
    procedure tvFilesSelectionChanged(Sender: TObject);
  private
    FRootFolder: string;
    FEntries: TFPObjectList;
    FSelectedFiles: TFPList;
    FCurrentCoverIndex: integer;
    FUpdatingUI: boolean;
    FCommonEditedSinceSelect: boolean;
    function AddEntry(AKind: TNodeKind; const APath: string): TFileEntry;
    procedure ApplyCommonChangesToSelected;
    procedure ApplyCommonTagsToReader(AReader: TTagReader; const ACommon: TCommonTags;
      TitleChk, ArtistChk, AlbumChk, AlbumArtistChk, GenreChk, YearChk, TrackChk, CommentChk: boolean);
    function ConfirmDiscardUnsaved: boolean;
    function CreateFrameForTags(ATags: TTags; const AFrameID, AValue, ALang, ADesc: string): TFrameElement;
    function DisplayFrameID(ATags: TTags; const RawID: string): string;
    procedure EnsureReaderLoaded(Entry: TFileEntry);
    function FormatDuration(MS: int64): string;
    function HasAnyDirtyFiles: boolean;
    procedure LoadFolder(const AFolder: string);
    procedure MarkEntryDirty(Entry: TFileEntry; IsDirty: boolean);
    function NormalizeFrameID(ATags: TTags; const DisplayID: string): string;
    procedure PopulateFolderNode(ParentNode: TTreeNode; const FolderPath: string);
    procedure PopulateGenreCombo;
    procedure RefreshCoverArt;
    procedure RefreshFileInfo;
    procedure RefreshFramesList;
    procedure RefreshSelectionUI;
    procedure RefreshTreeNodeCaption(Entry: TFileEntry);
    function SaveEntryList(List: TFPList): integer;
    procedure UpdateActionStates;
    procedure UpdateTreeSummary;
  public
  end;

var
  fmMain: TfmMain;

implementation

{$R *.lfm}

uses
  RegisterAllReader, tag_id3v2, tag_vorbis, tag_MP4, tag_APE, tag_wma;

function CompareCaseInsensitive(List: TStringList; Index1, Index2: Integer): Integer;
begin
  Result := UTF8CompareText(List[Index1], List[Index2]);
end;

function SanitizeFileNamePart(const S: string): string;
const
  BadChars: set of char = ['/', '\', ':', '*', '?', '"', '<', '>', '|'];
var
  i: integer;
begin
  Result := Trim(S);
  for i := 1 to Length(Result) do
    if Result[i] in BadChars then
      Result[i] := '_';
end;

function ExtractTagsFromPattern(const FullPath, Pattern: string; var Tags: TCommonTags): boolean;
var
  WorkPattern, WorkPath, TokenName, Delim, Extracted: string;
  Tokens, Delims, Values: TStringList;
  pStart, pEnd, idx, dPos, slashCount, i: integer;
  Segs: TStringList;
begin
  Result := False;
  WorkPattern := Trim(Pattern);
  if WorkPattern = '' then
    Exit;

  Tokens := TStringList.Create;
  Delims := TStringList.Create;
  Values := TStringList.Create;
  Segs := TStringList.Create;
  try
    // Normalize path relative to directory depth requested by pattern
    slashCount := 0;
    for i := 1 to Length(WorkPattern) do
      if WorkPattern[i] = '/' then
        Inc(slashCount);

    WorkPath := ChangeFileExt(FullPath, '');
    if slashCount = 0 then
      WorkPath := ExtractFileName(WorkPath)
    else
    begin
      while WorkPath <> '' do
      begin
        Segs.Insert(0, ExtractFileName(WorkPath));
        if Segs.Count = slashCount + 1 then
          Break;
        WorkPath := ExcludeTrailingPathDelimiter(ExtractFileDir(WorkPath));
        if WorkPath = ExtractFileDir(WorkPath) then
          Break;
      end;
      WorkPath := '';
      for i := 0 to Segs.Count - 1 do
      begin
        if i > 0 then WorkPath := WorkPath + '/';
        WorkPath := WorkPath + Segs[i];
      end;
    end;

    idx := 1;
    while idx <= Length(WorkPattern) do
    begin
      pStart := Pos('%{', Copy(WorkPattern, idx, MaxInt));
      if pStart = 0 then
        Break;
      pStart := idx + pStart - 1;
      Delims.Add(Copy(WorkPattern, idx, pStart - idx));
      pEnd := Pos('}', Copy(WorkPattern, pStart + 2, MaxInt));
      if pEnd = 0 then
        Break;
      pEnd := (pStart + 2) + pEnd - 1;
      TokenName := LowerCase(Trim(Copy(WorkPattern, pStart + 2, pEnd - (pStart + 2))));
      Tokens.Add(TokenName);
      idx := pEnd + 1;
    end;
    if Tokens.Count = 0 then
      Exit;
    Delims.Add(Copy(WorkPattern, idx, MaxInt)); // trailing delimiter

    // Match prefix delimiter
    if Delims[0] <> '' then
    begin
      if not WorkPath.StartsWith(Delims[0]) then
        Exit;
      Delete(WorkPath, 1, Length(Delims[0]));
    end;

    for i := 0 to Tokens.Count - 1 do
    begin
      Delim := Delims[i + 1];
      if Delim = '' then
      begin
        Extracted := WorkPath;
        WorkPath := '';
      end
      else
      begin
        dPos := Pos(Delim, WorkPath);
        if dPos = 0 then
          Exit;
        Extracted := Copy(WorkPath, 1, dPos - 1);
        Delete(WorkPath, 1, dPos + Length(Delim) - 1);
      end;
      Values.Add(Trim(Extracted));
    end;

    for i := 0 to Tokens.Count - 1 do
    begin
      TokenName := Tokens[i];
      Extracted := Values[i];
      if TokenName = 'title' then Tags.Title := Extracted
      else if TokenName = 'artist' then Tags.Artist := Extracted
      else if TokenName = 'album' then Tags.Album := Extracted
      else if TokenName = 'albumartist' then Tags.AlbumArtist := Extracted
      else if TokenName = 'genre' then Tags.Genre := Extracted
      else if TokenName = 'year' then Tags.Year := Extracted
      else if TokenName = 'comment' then Tags.Comment := Extracted
      else if TokenName = 'track' then
      begin
        Tags.TrackString := Extracted;
        Tags.Track := ExtractTrack(Extracted);
      end;
    end;
    Result := True;
  finally
    Segs.Free;
    Values.Free;
    Delims.Free;
    Tokens.Free;
  end;
end;

function FormatFilenameFromPattern(const Pattern: string; const Tags: TCommonTags): string;
var
  TrackStr: string;
begin
  Result := Pattern;
  // Use only filename part if pattern contains directory separator
  if Pos('/', Result) > 0 then
    Result := Copy(Result, LastDelimiter('/', Result) + 1, MaxInt);

  if Tags.Track > 0 then
    TrackStr := Format('%.2d', [Tags.Track])
  else
    TrackStr := SanitizeFileNamePart(Tags.TrackString);

  Result := StringReplace(Result, '%{track}', TrackStr, [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '%{title}', SanitizeFileNamePart(Tags.Title), [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '%{artist}', SanitizeFileNamePart(Tags.Artist), [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '%{album}', SanitizeFileNamePart(Tags.Album), [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '%{albumartist}', SanitizeFileNamePart(Tags.AlbumArtist), [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '%{year}', SanitizeFileNamePart(Tags.Year), [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '%{genre}', SanitizeFileNamePart(Tags.Genre), [rfReplaceAll, rfIgnoreCase]);
  Result := Trim(Result);
end;

{ TFileEntry }

destructor TFileEntry.Destroy;
begin
  FreeAndNil(Reader);
  inherited Destroy;
end;

{ TfmMain }

procedure TfmMain.FormCreate(Sender: TObject);
var
  StartDir: string;
begin
  FEntries := TFPObjectList.Create(True);
  FSelectedFiles := TFPList.Create;
  FCurrentCoverIndex := 0;
  FUpdatingUI := False;
  FCommonEditedSinceSelect := False;

  miOpenFolder.ShortCut := Menus.ShortCut(Ord('O'), [ssCtrl]);
  miRefresh.ShortCut := VK_F5;
  miSave.ShortCut := Menus.ShortCut(Ord('S'), [ssCtrl]);
  miSaveAll.ShortCut := Menus.ShortCut(Ord('S'), [ssCtrl, ssShift]);
  miQuit.ShortCut := Menus.ShortCut(Ord('Q'), [ssCtrl]);
  miAddFrame.ShortCut := Menus.ShortCut(Ord('A'), [ssCtrl, ssShift]);
  miEditFrame.ShortCut := VK_F2;

  edTitle.TextHint := '';
  edFilter.TextHint := 'Type to filter files...';

  PopulateGenreCombo;

  StartDir := '';
  if (ParamCount >= 1) and DirectoryExistsUTF8(ParamStrUTF8(1)) then
    StartDir := ParamStrUTF8(1)
  else if DirectoryExistsUTF8(IncludeTrailingPathDelimiter(GetCurrentDirUTF8) + 'examples' + PathDelim + 'demosound') then
    StartDir := IncludeTrailingPathDelimiter(GetCurrentDirUTF8) + 'examples' + PathDelim + 'demosound'
  else
    StartDir := GetUserDir;

  LoadFolder(StartDir);
end;

procedure TfmMain.FormDestroy(Sender: TObject);
begin
  FSelectedFiles.Free;
  FEntries.Free;
end;

procedure TfmMain.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  CanClose := ConfirmDiscardUnsaved;
end;

procedure TfmMain.PopulateGenreCombo;
var
  i: integer;
begin
  cmbGenre.Items.BeginUpdate;
  try
    cmbGenre.Items.Clear;
    for i := 0 to ID3_MaxGenreExtended do
      cmbGenre.Items.Add(v1Genres[i]);
  finally
    cmbGenre.Items.EndUpdate;
  end;
end;

function TfmMain.AddEntry(AKind: TNodeKind; const APath: string): TFileEntry;
begin
  Result := TFileEntry.Create;
  Result.Kind := AKind;
  Result.FullPath := APath;
  Result.Populated := False;
  Result.Reader := nil;
  Result.Dirty := False;
  FEntries.Add(Result);
end;

function TfmMain.HasAnyDirtyFiles: boolean;
var
  i: integer;
begin
  Result := False;
  for i := 0 to FEntries.Count - 1 do
    if TFileEntry(FEntries[i]).Dirty then
      Exit(True);
end;

function TfmMain.ConfirmDiscardUnsaved: boolean;
var
  Reply: TModalResult;
  AllDirty: TFPList;
  i: integer;
begin
  ApplyCommonChangesToSelected;
  if not HasAnyDirtyFiles then
    Exit(True);

  Reply := MessageDlg('Unsaved Changes',
    'There are modified files with unsaved tags. Save changes before continuing?',
    mtConfirmation, [mbYes, mbNo, mbCancel], 0);
  case Reply of
    mrYes:
      begin
        AllDirty := TFPList.Create;
        try
          for i := 0 to FEntries.Count - 1 do
            if TFileEntry(FEntries[i]).Dirty then
              AllDirty.Add(FEntries[i]);
          SaveEntryList(AllDirty);
        finally
          AllDirty.Free;
        end;
        Result := not HasAnyDirtyFiles;
      end;
    mrNo:
      Result := True;
  else
    Result := False;
  end;
end;

procedure TfmMain.LoadFolder(const AFolder: string);
var
  CleanFolder: string;
  RootNode: TTreeNode;
  RootEntry: TFileEntry;
begin
  if not DirectoryExistsUTF8(AFolder) then
  begin
    MessageDlg('Folder Not Found', 'Directory does not exist: ' + AFolder, mtWarning, [mbOK], 0);
    Exit;
  end;

  CleanFolder := ExpandFileNameUTF8(ExcludeTrailingPathDelimiter(AFolder));
  if CleanFolder = '' then
    CleanFolder := AFolder;

  FRootFolder := CleanFolder;
  edFolder.Text := FRootFolder;

  tvFiles.BeginUpdate;
  try
    tvFiles.Items.Clear;
    FSelectedFiles.Clear;
    FEntries.Clear;

    RootEntry := AddEntry(nkFolder, FRootFolder);
    RootNode := tvFiles.Items.AddObject(nil, ExtractFileName(FRootFolder), RootEntry);
    if RootNode.Text = '' then
      RootNode.Text := FRootFolder;
    PopulateFolderNode(RootNode, FRootFolder);
    RootNode.Expand(False);
  finally
    tvFiles.EndUpdate;
  end;

  FCommonEditedSinceSelect := False;
  RefreshSelectionUI;
  UpdateTreeSummary;
end;

procedure TfmMain.PopulateFolderNode(ParentNode: TTreeNode; const FolderPath: string);
var
  SR: TSearchRec;
  SearchMask, FullItem, FilterStr: string;
  Dirs, Files: TStringList;
  i: integer;
  Entry: TFileEntry;
  ChildNode: TTreeNode;
begin
  if Assigned(ParentNode.Data) then
    TFileEntry(ParentNode.Data).Populated := True;

  ParentNode.DeleteChildren;
  Dirs := TStringList.Create;
  Files := TStringList.Create;
  try
    FilterStr := LowerCase(Trim(edFilter.Text));
    SearchMask := IncludeTrailingPathDelimiter(FolderPath) + '*';
    if FindFirstUTF8(SearchMask, faAnyFile, SR) = 0 then
    begin
      try
        repeat
          if (SR.Name = '.') or (SR.Name = '..') then
            Continue;
          FullItem := IncludeTrailingPathDelimiter(FolderPath) + SR.Name;
          if (SR.Attr and faDirectory) <> 0 then
            Dirs.Add(SR.Name)
          else if AudioTag.IdentifyKind(FullItem).ClassName <> 'TDummyReader' then
          begin
            if (FilterStr = '') or (Pos(FilterStr, LowerCase(SR.Name)) > 0) then
              Files.Add(SR.Name);
          end;
        until FindNextUTF8(SR) <> 0;
      finally
        FindCloseUTF8(SR);
      end;
    end;

    Dirs.CustomSort(@CompareCaseInsensitive);
    Files.CustomSort(@CompareCaseInsensitive);

    for i := 0 to Dirs.Count - 1 do
    begin
      FullItem := IncludeTrailingPathDelimiter(FolderPath) + Dirs[i];
      Entry := AddEntry(nkFolder, FullItem);
      ChildNode := tvFiles.Items.AddChildObject(ParentNode, '[' + Dirs[i] + ']', Entry);
      ChildNode.HasChildren := True;
    end;

    for i := 0 to Files.Count - 1 do
    begin
      FullItem := IncludeTrailingPathDelimiter(FolderPath) + Files[i];
      Entry := AddEntry(nkFile, FullItem);
      tvFiles.Items.AddChildObject(ParentNode, Files[i], Entry);
    end;
  finally
    Dirs.Free;
    Files.Free;
  end;
end;

procedure TfmMain.tvFilesExpanding(Sender: TObject; Node: TTreeNode; var AllowExpansion: Boolean);
var
  Entry: TFileEntry;
begin
  AllowExpansion := True;
  if not Assigned(Node.Data) then
    Exit;
  Entry := TFileEntry(Node.Data);
  if (Entry.Kind = nkFolder) and (not Entry.Populated) then
  begin
    tvFiles.BeginUpdate;
    try
      PopulateFolderNode(Node, Entry.FullPath);
    finally
      tvFiles.EndUpdate;
    end;
  end;
end;

procedure TfmMain.EnsureReaderLoaded(Entry: TFileEntry);
var
  KindClass: TTagReaderClass;
begin
  if Assigned(Entry.Reader) then
    Exit;
  KindClass := IdentifyKind(Entry.FullPath);
  Entry.Reader := KindClass.Create;
  Entry.Reader.LoadFromFile(Entry.FullPath);
end;

procedure TfmMain.tvFilesSelectionChanged(Sender: TObject);
var
  i: integer;
  Node: TTreeNode;
  Entry: TFileEntry;
begin
  if FCommonEditedSinceSelect then
    ApplyCommonChangesToSelected;

  FSelectedFiles.Clear;
  for i := 0 to tvFiles.SelectionCount - 1 do
  begin
    Node := tvFiles.Selections[i];
    if Assigned(Node) and Assigned(Node.Data) then
    begin
      Entry := TFileEntry(Node.Data);
      if Entry.Kind = nkFile then
      begin
        EnsureReaderLoaded(Entry);
        FSelectedFiles.Add(Entry);
      end;
    end;
  end;

  FCurrentCoverIndex := 0;
  FCommonEditedSinceSelect := False;
  RefreshSelectionUI;
  UpdateTreeSummary;
end;

procedure TfmMain.CommonFieldChange(Sender: TObject);
begin
  if FUpdatingUI then
    Exit;
  FCommonEditedSinceSelect := True;
  if Sender = edTitle then cbTitle.Checked := True
  else if Sender = edArtist then cbArtist.Checked := True
  else if Sender = edAlbum then cbAlbum.Checked := True
  else if Sender = edAlbumArtist then cbAlbumArtist.Checked := True
  else if Sender = cmbGenre then cbGenre.Checked := True
  else if Sender = edYear then cbYear.Checked := True
  else if Sender = edTrack then cbTrack.Checked := True
  else if Sender = meComment then cbComment.Checked := True;
end;

function TfmMain.FormatDuration(MS: int64): string;
var
  TotalSec: int64;
begin
  if MS <= 0 then
    Exit('00:00');
  TotalSec := MS div 1000;
  Result := Format('%.2d:%.2d', [TotalSec div 60, TotalSec mod 60]);
end;

procedure TfmMain.RefreshFileInfo;
var
  Entry: TFileEntry;
  AllUpd: boolean;
  i, UpdCount: integer;
  FmtStr: string;
begin
  if FSelectedFiles.Count = 0 then
  begin
    lblFileInfo.Caption := 'No audio file selected';
    lblMediaInfo.Caption := 'Choose one or more files from the folder tree on the left';
    StatusBar1.Panels[1].Text := '';
    Exit;
  end;

  if FSelectedFiles.Count = 1 then
  begin
    Entry := TFileEntry(FSelectedFiles[0]);
    lblFileInfo.Caption := Entry.FullPath;
    if Assigned(Entry.Reader) then
    begin
      if Entry.Reader.Tags <> nil then
        FmtStr := Entry.Reader.Tags.ClassName
      else
        FmtStr := Entry.Reader.ClassName;
      lblMediaInfo.Caption := Format('Format: %s  |  Duration: %s  |  Bitrate: %d kbps  |  Sample Rate: %d Hz  |  Channels: %s  |  Writable: %s',
        [FmtStr,
         FormatDuration(Entry.Reader.Duration),
         Entry.Reader.MediaProperty.BitRate,
         Entry.Reader.MediaProperty.Sampling,
         Entry.Reader.MediaProperty.ChannelMode,
         BoolToStr(Entry.Reader.isUpdateable, 'Yes', 'Read-only')]);
      StatusBar1.Panels[1].Text := ExtractFileName(Entry.FullPath) + ' (' + FmtStr + ')';
    end;
  end
  else
  begin
    UpdCount := 0;
    for i := 0 to FSelectedFiles.Count - 1 do
      if TFileEntry(FSelectedFiles[i]).Reader.isUpdateable then
        Inc(UpdCount);
    AllUpd := UpdCount = FSelectedFiles.Count;
    lblFileInfo.Caption := Format('%d audio files selected', [FSelectedFiles.Count]);
    lblMediaInfo.Caption := Format('Multi-file edit mode (%d of %d writable). Checked fields overwrite all selected files.',
      [UpdCount, FSelectedFiles.Count]);
    StatusBar1.Panels[1].Text := Format('%d files selected%s',
      [FSelectedFiles.Count, BoolToStr(AllUpd, '', ' (some read-only)')]);
  end;
end;

procedure TfmMain.RefreshSelectionUI;
var
  i: integer;
  CT, FirstCT: TCommonTags;
  SameTitle, SameArtist, SameAlbum, SameAlbumArtist, SameGenre, SameYear, SameTrack, SameComment: boolean;
  TrackDisp, FirstTrackDisp: string;
begin
  FUpdatingUI := True;
  try
    RefreshFileInfo;

    if FSelectedFiles.Count = 0 then
    begin
      edTitle.Text := '';
      edArtist.Text := '';
      edAlbum.Text := '';
      edAlbumArtist.Text := '';
      cmbGenre.Text := '';
      edYear.Text := '';
      edTrack.Text := '';
      meComment.Clear;

      cbTitle.Checked := False;
      cbArtist.Checked := False;
      cbAlbum.Checked := False;
      cbAlbumArtist.Checked := False;
      cbGenre.Checked := False;
      cbYear.Checked := False;
      cbTrack.Checked := False;
      cbComment.Checked := False;

      edTitle.TextHint := '';
      edArtist.TextHint := '';
      edAlbum.TextHint := '';
      edAlbumArtist.TextHint := '';
      edYear.TextHint := '';
      edTrack.TextHint := '';
    end
    else
    begin
      FirstCT := TFileEntry(FSelectedFiles[0]).Reader.GetCommonTags;
      if FirstCT.TrackString <> '' then
        FirstTrackDisp := FirstCT.TrackString
      else if FirstCT.Track > 0 then
        FirstTrackDisp := IntToStr(FirstCT.Track)
      else
        FirstTrackDisp := '';

      SameTitle := True;
      SameArtist := True;
      SameAlbum := True;
      SameAlbumArtist := True;
      SameGenre := True;
      SameYear := True;
      SameTrack := True;
      SameComment := True;

      for i := 1 to FSelectedFiles.Count - 1 do
      begin
        CT := TFileEntry(FSelectedFiles[i]).Reader.GetCommonTags;
        if CT.TrackString <> '' then
          TrackDisp := CT.TrackString
        else if CT.Track > 0 then
          TrackDisp := IntToStr(CT.Track)
        else
          TrackDisp := '';

        if CT.Title <> FirstCT.Title then SameTitle := False;
        if CT.Artist <> FirstCT.Artist then SameArtist := False;
        if CT.Album <> FirstCT.Album then SameAlbum := False;
        if CT.AlbumArtist <> FirstCT.AlbumArtist then SameAlbumArtist := False;
        if CT.Genre <> FirstCT.Genre then SameGenre := False;
        if CT.Year <> FirstCT.Year then SameYear := False;
        if TrackDisp <> FirstTrackDisp then SameTrack := False;
        if CT.Comment <> FirstCT.Comment then SameComment := False;
      end;

      if SameTitle then begin edTitle.Text := FirstCT.Title; edTitle.TextHint := ''; cbTitle.Checked := True; end
      else begin edTitle.Text := ''; edTitle.TextHint := '<keep existing>'; cbTitle.Checked := False; end;

      if SameArtist then begin edArtist.Text := FirstCT.Artist; edArtist.TextHint := ''; cbArtist.Checked := True; end
      else begin edArtist.Text := ''; edArtist.TextHint := '<keep existing>'; cbArtist.Checked := False; end;

      if SameAlbum then begin edAlbum.Text := FirstCT.Album; edAlbum.TextHint := ''; cbAlbum.Checked := True; end
      else begin edAlbum.Text := ''; edAlbum.TextHint := '<keep existing>'; cbAlbum.Checked := False; end;

      if SameAlbumArtist then begin edAlbumArtist.Text := FirstCT.AlbumArtist; edAlbumArtist.TextHint := ''; cbAlbumArtist.Checked := True; end
      else begin edAlbumArtist.Text := ''; edAlbumArtist.TextHint := '<keep existing>'; cbAlbumArtist.Checked := False; end;

      if SameGenre then begin cmbGenre.Text := FirstCT.Genre; cbGenre.Checked := True; end
      else begin cmbGenre.Text := ''; cbGenre.Checked := False; end;

      if SameYear then begin edYear.Text := FirstCT.Year; edYear.TextHint := ''; cbYear.Checked := True; end
      else begin edYear.Text := ''; edYear.TextHint := '<keep existing>'; cbYear.Checked := False; end;

      if SameTrack then begin edTrack.Text := FirstTrackDisp; edTrack.TextHint := ''; cbTrack.Checked := True; end
      else begin edTrack.Text := ''; edTrack.TextHint := '<keep existing>'; cbTrack.Checked := False; end;

      if SameComment then begin meComment.Text := FirstCT.Comment; cbComment.Checked := True; end
      else begin meComment.Clear; cbComment.Checked := False; end;
    end;
  finally
    FUpdatingUI := False;
  end;

  RefreshFramesList;
  RefreshCoverArt;
  UpdateActionStates;
end;

function TfmMain.DisplayFrameID(ATags: TTags; const RawID: string): string;
var
  i: integer;
begin
  if (ATags is TMp4Tags) and (Length(RawID) = 4) and (RawID[1] = #169) then
    Result := #$C2#$A9 + Copy(RawID, 2, 3)
  else
  begin
    Result := RawID;
    for i := 1 to Length(Result) do
      if Ord(Result[i]) < 32 then
        Result[i] := '?';
  end;
end;

function TfmMain.NormalizeFrameID(ATags: TTags; const DisplayID: string): string;
begin
  Result := Trim(DisplayID);
  if ATags is TMp4Tags then
  begin
    Result := StringReplace(Result, #$C2#$A9, #169, [rfReplaceAll]);
    if Length(Result) > 4 then
      Result := Copy(Result, 1, 4);
  end
  else if (ATags is TID3Tags) or (ATags is TVorbisTags) or (ATags is TAPETags) then
    Result := UpperCase(Result);
end;

procedure TfmMain.RefreshFramesList;
var
  Entry: TFileEntry;
  Frame: TFrameElement;
  Item: TListItem;
  i, j, k: integer;
  SeenIDs, SeenVals: TStringList;
  DispID, ValStr: string;
  Mixed: boolean;
begin
  lvFrames.Items.BeginUpdate;
  try
    lvFrames.Items.Clear;
    if FSelectedFiles.Count = 0 then
      Exit;

    if FSelectedFiles.Count = 1 then
    begin
      Entry := TFileEntry(FSelectedFiles[0]);
      if not Assigned(Entry.Reader.Tags) then
        Exit;
      for i := 0 to Entry.Reader.Tags.Count - 1 do
      begin
        Frame := Entry.Reader.Tags.Frames[i];
        Item := lvFrames.Items.Add;
        Item.Caption := DisplayFrameID(Entry.Reader.Tags, Frame.ID);
        if Frame is TID3FrameComment then
          Item.SubItems.Add(Format('[%s | %s] %s',
            [TID3FrameComment(Frame).LanguageID, TID3FrameComment(Frame).Description, Frame.AsString]))
        else
          Item.SubItems.Add(Frame.AsString);
        Item.SubItems.Add(IntToStr(Frame.Size));
        Item.Data := Frame;
      end;
    end
    else
    begin
      // Aggregate frame IDs across all selected files
      SeenIDs := TStringList.Create;
      SeenVals := TStringList.Create;
      try
        for i := 0 to FSelectedFiles.Count - 1 do
        begin
          Entry := TFileEntry(FSelectedFiles[i]);
          if not Assigned(Entry.Reader.Tags) then
            Continue;
          for j := 0 to Entry.Reader.Tags.Count - 1 do
          begin
            Frame := Entry.Reader.Tags.Frames[j];
            DispID := DisplayFrameID(Entry.Reader.Tags, Frame.ID);
            if SeenIDs.IndexOf(DispID) < 0 then
              SeenIDs.Add(DispID);
          end;
        end;

        for k := 0 to SeenIDs.Count - 1 do
        begin
          DispID := SeenIDs[k];
          SeenVals.Clear;
          Mixed := False;
          ValStr := '';
          for i := 0 to FSelectedFiles.Count - 1 do
          begin
            Entry := TFileEntry(FSelectedFiles[i]);
            if Assigned(Entry.Reader.Tags) then
              Frame := Entry.Reader.Tags.FramesByID[NormalizeFrameID(Entry.Reader.Tags, DispID)]
            else
              Frame := nil;
            if Assigned(Frame) then
            begin
              if SeenVals.Count = 0 then
              begin
                ValStr := Frame.AsString;
                SeenVals.Add(ValStr);
              end
              else if Frame.AsString <> ValStr then
                Mixed := True;
            end
            else if SeenVals.Count > 0 then
              Mixed := True;
          end;

          Item := lvFrames.Items.Add;
          Item.Caption := DispID;
          if Mixed then
            Item.SubItems.Add('<multiple values>')
          else
            Item.SubItems.Add(ValStr);
          Item.SubItems.Add('-');
          Item.Data := nil;
        end;
      finally
        SeenVals.Free;
        SeenIDs.Free;
      end;
    end;
  finally
    lvFrames.Items.EndUpdate;
  end;
end;

procedure TfmMain.RefreshCoverArt;
var
  Entry: TFileEntry;
  ImgElem: TImageElement;
  ImgCount: integer;
begin
  imgCover.Picture.Clear;
  if FSelectedFiles.Count = 0 then
  begin
    lblCoverInfo.Caption := 'No image';
    btnPrevCover.Enabled := False;
    btnNextCover.Enabled := False;
    btnExportCover.Enabled := False;
    Exit;
  end;

  Entry := TFileEntry(FSelectedFiles[0]);
  if not Assigned(Entry.Reader.Tags) then
    ImgCount := 0
  else
    ImgCount := Entry.Reader.Tags.ImageCount;

  if ImgCount <= 0 then
  begin
    lblCoverInfo.Caption := 'No embedded image';
    btnPrevCover.Enabled := False;
    btnNextCover.Enabled := False;
    btnExportCover.Enabled := False;
    Exit;
  end;

  if FCurrentCoverIndex >= ImgCount then
    FCurrentCoverIndex := ImgCount - 1;
  if FCurrentCoverIndex < 0 then
    FCurrentCoverIndex := 0;

  ImgElem := Entry.Reader.Tags.Images[FCurrentCoverIndex];
  lblCoverInfo.Caption := Format('%d/%d  %s (%d KB)',
    [FCurrentCoverIndex + 1, ImgCount, ImgElem.MIMEType, ImgElem.Image.Size div 1024]);
  try
    ImgElem.Image.Position := 0;
    imgCover.Picture.LoadFromStream(ImgElem.Image);
    ImgElem.Image.Position := 0;
  except
    on E: Exception do
      lblCoverInfo.Caption := Format('%d/%d  Unsupported image', [FCurrentCoverIndex + 1, ImgCount]);
  end;

  btnPrevCover.Enabled := FCurrentCoverIndex > 0;
  btnNextCover.Enabled := FCurrentCoverIndex < ImgCount - 1;
  btnExportCover.Enabled := ImgElem.Image.Size > 0;
end;

procedure TfmMain.UpdateActionStates;
var
  HasSel, HasWritableSel, HasSelectedDirty, HasAnyDirty, HasFrameSel: boolean;
  i: integer;
begin
  HasSel := FSelectedFiles.Count > 0;
  HasWritableSel := False;
  HasSelectedDirty := False;
  for i := 0 to FSelectedFiles.Count - 1 do
  begin
    if TFileEntry(FSelectedFiles[i]).Reader.isUpdateable then
      HasWritableSel := True;
    if TFileEntry(FSelectedFiles[i]).Dirty then
      HasSelectedDirty := True;
  end;
  HasAnyDirty := HasAnyDirtyFiles;
  HasFrameSel := lvFrames.Selected <> nil;

  btnApplyCommon.Enabled := HasWritableSel;
  btnClearCommon.Enabled := HasWritableSel;
  btnFromFilename.Enabled := HasWritableSel;
  btnToFilename.Enabled := (FSelectedFiles.Count = 1);

  btnAddFrame.Enabled := HasWritableSel;
  btnEditFrame.Enabled := HasWritableSel and HasFrameSel;
  btnRemoveFrame.Enabled := HasWritableSel and HasFrameSel;

  btnSave.Enabled := HasSelectedDirty or (HasWritableSel and FCommonEditedSinceSelect);
  btnSaveAll.Enabled := HasAnyDirty or (HasWritableSel and FCommonEditedSinceSelect);
  btnRevert.Enabled := HasSel;

  miSave.Enabled := btnSave.Enabled;
  miSaveAll.Enabled := btnSaveAll.Enabled;
  miRevert.Enabled := btnRevert.Enabled;
  miAddFrame.Enabled := btnAddFrame.Enabled;
  miEditFrame.Enabled := btnEditFrame.Enabled;
  miRemoveFrame.Enabled := btnRemoveFrame.Enabled;
  miFromFilename.Enabled := btnFromFilename.Enabled;
  miToFilename.Enabled := btnToFilename.Enabled;
end;

procedure TfmMain.UpdateTreeSummary;
var
  i, DirtyCount: integer;
begin
  DirtyCount := 0;
  for i := 0 to FEntries.Count - 1 do
    if TFileEntry(FEntries[i]).Dirty then
      Inc(DirtyCount);

  lblTreeSummary.Caption := Format('Selected: %d  |  Unsaved: %d', [FSelectedFiles.Count, DirtyCount]);
  StatusBar1.Panels[0].Text := FRootFolder;
  if DirtyCount > 0 then
    StatusBar1.Panels[2].Text := Format('%d modified', [DirtyCount])
  else
    StatusBar1.Panels[2].Text := 'Clean';
end;

procedure TfmMain.RefreshTreeNodeCaption(Entry: TFileEntry);
var
  i: integer;
  Node: TTreeNode;
  BaseName: string;
begin
  BaseName := ExtractFileName(Entry.FullPath);
  for i := 0 to tvFiles.Items.Count - 1 do
  begin
    Node := tvFiles.Items[i];
    if Node.Data = Pointer(Entry) then
    begin
      if Entry.Dirty then
        Node.Text := '* ' + BaseName
      else
        Node.Text := BaseName;
      Break;
    end;
  end;
end;

procedure TfmMain.MarkEntryDirty(Entry: TFileEntry; IsDirty: boolean);
begin
  Entry.Dirty := IsDirty;
  RefreshTreeNodeCaption(Entry);
  UpdateTreeSummary;
  UpdateActionStates;
end;

procedure RemoveFramesByIDs(ATags: TTags; const IDs: array of string);
var
  i, j: integer;
  F: TFrameElement;
begin
  for i := ATags.Count - 1 downto 0 do
  begin
    F := ATags.Frames[i];
    for j := Low(IDs) to High(IDs) do
      if SameText(F.ID, IDs[j]) then
      begin
        ATags.Remove(F);
        Break;
      end;
  end;
end;

procedure TfmMain.ApplyCommonTagsToReader(AReader: TTagReader; const ACommon: TCommonTags;
  TitleChk, ArtistChk, AlbumChk, AlbumArtistChk, GenreChk, YearChk, TrackChk, CommentChk: boolean);
var
  Merged: TCommonTags;
  T: TTags;
begin
  if (not Assigned(AReader)) or (not AReader.isUpdateable) then
    Exit;

  Merged := AReader.GetCommonTags;
  if TitleChk then Merged.Title := ACommon.Title;
  if ArtistChk then Merged.Artist := ACommon.Artist;
  if AlbumChk then Merged.Album := ACommon.Album;
  if AlbumArtistChk then Merged.AlbumArtist := ACommon.AlbumArtist;
  if GenreChk then Merged.Genre := ACommon.Genre;
  if YearChk then Merged.Year := ACommon.Year;
  if TrackChk then
  begin
    Merged.TrackString := ACommon.TrackString;
    Merged.Track := ACommon.Track;
  end;
  if CommentChk then Merged.Comment := ACommon.Comment;

  AReader.SetCommonTags(Merged);

  // Explicitly remove frames when the user intentionally clears a checked field
  T := AReader.Tags;
  if not Assigned(T) then
    Exit;
  if TitleChk and (Merged.Title = '') then
  begin
    if T is TID3Tags then RemoveFramesByIDs(T, ['TIT2', 'TT2'])
    else if T is TMp4Tags then RemoveFramesByIDs(T, [#169 + 'nam'])
    else RemoveFramesByIDs(T, ['TITLE']);
  end;
  if ArtistChk and (Merged.Artist = '') then
  begin
    if T is TID3Tags then RemoveFramesByIDs(T, ['TPE1', 'TP1'])
    else if T is TMp4Tags then RemoveFramesByIDs(T, [#169 + 'ART'])
    else if T is TWMATags then RemoveFramesByIDs(T, ['AUTHOR'])
    else RemoveFramesByIDs(T, ['ARTIST']);
  end;
  if AlbumChk and (Merged.Album = '') then
  begin
    if T is TID3Tags then RemoveFramesByIDs(T, ['TALB', 'TAL'])
    else if T is TMp4Tags then RemoveFramesByIDs(T, [#169 + 'alb'])
    else if T is TWMATags then RemoveFramesByIDs(T, ['WM/ALBUMTITLE'])
    else RemoveFramesByIDs(T, ['ALBUM']);
  end;
  if AlbumArtistChk and (Merged.AlbumArtist = '') then
  begin
    if T is TID3Tags then RemoveFramesByIDs(T, ['TPE2', 'TP2'])
    else if T is TMp4Tags then RemoveFramesByIDs(T, ['aART'])
    else if T is TWMATags then RemoveFramesByIDs(T, ['WM/ALBUMARTIST'])
    else RemoveFramesByIDs(T, ['ALBUMARTIST']);
  end;
  if GenreChk and (Merged.Genre = '') then
  begin
    if T is TID3Tags then RemoveFramesByIDs(T, ['TCON', 'TCO'])
    else if T is TMp4Tags then RemoveFramesByIDs(T, [#169 + 'gen', 'gnre'])
    else if T is TWMATags then RemoveFramesByIDs(T, ['WM/GENRE'])
    else RemoveFramesByIDs(T, ['GENRE']);
  end;
  if YearChk and (Merged.Year = '') then
  begin
    if T is TID3Tags then RemoveFramesByIDs(T, ['TDRC', 'TYER', 'TYE'])
    else if T is TMp4Tags then RemoveFramesByIDs(T, [#169 + 'day'])
    else if T is TWMATags then RemoveFramesByIDs(T, ['WM/YEAR'])
    else RemoveFramesByIDs(T, ['DATE', 'YEAR']);
  end;
  if TrackChk and (Merged.TrackString = '') and (Merged.Track = 0) then
  begin
    if T is TID3Tags then RemoveFramesByIDs(T, ['TRCK', 'TRK'])
    else if T is TMp4Tags then RemoveFramesByIDs(T, ['trkn', #169 + 'trk'])
    else if T is TWMATags then RemoveFramesByIDs(T, ['WM/TRACKNUMBER'])
    else RemoveFramesByIDs(T, ['TRACK', 'TRACKNUMBER']);
  end;
  if CommentChk and (Merged.Comment = '') then
  begin
    if T is TID3Tags then RemoveFramesByIDs(T, ['COMM', 'COM'])
    else if T is TMp4Tags then RemoveFramesByIDs(T, [#169 + 'cmt'])
    else if T is TWMATags then RemoveFramesByIDs(T, ['WM/DESCRIPTION'])
    else RemoveFramesByIDs(T, ['COMMENT', 'DESCRIPTION']);
  end;
end;

procedure TfmMain.ApplyCommonChangesToSelected;
var
  InputCommon: TCommonTags;
  i: integer;
  Entry: TFileEntry;
  CommentText: string;
begin
  if (FSelectedFiles.Count = 0) or (not FCommonEditedSinceSelect) then
    Exit;

  InputCommon := Default(TCommonTags);
  InputCommon.Title := edTitle.Text;
  InputCommon.Artist := edArtist.Text;
  InputCommon.Album := edAlbum.Text;
  InputCommon.AlbumArtist := edAlbumArtist.Text;
  InputCommon.Genre := cmbGenre.Text;
  InputCommon.Year := Trim(edYear.Text);
  InputCommon.TrackString := Trim(edTrack.Text);
  InputCommon.Track := ExtractTrack(InputCommon.TrackString);

  CommentText := meComment.Lines.Text;
  if CommentText.EndsWith(#13#10) then
    Delete(CommentText, Length(CommentText) - 1, 2)
  else if CommentText.EndsWith(#10) then
    Delete(CommentText, Length(CommentText), 1);
  InputCommon.Comment := CommentText;

  for i := 0 to FSelectedFiles.Count - 1 do
  begin
    Entry := TFileEntry(FSelectedFiles[i]);
    if Entry.Reader.isUpdateable then
    begin
      ApplyCommonTagsToReader(Entry.Reader, InputCommon,
        cbTitle.Checked, cbArtist.Checked, cbAlbum.Checked, cbAlbumArtist.Checked,
        cbGenre.Checked, cbYear.Checked, cbTrack.Checked, cbComment.Checked);
      MarkEntryDirty(Entry, True);
    end;
  end;

  FCommonEditedSinceSelect := False;
end;

procedure TfmMain.btnApplyCommonClick(Sender: TObject);
begin
  FCommonEditedSinceSelect := True;
  ApplyCommonChangesToSelected;
  RefreshFramesList;
  UpdateActionStates;
end;

procedure TfmMain.btnClearCommonClick(Sender: TObject);
begin
  FUpdatingUI := True;
  try
    edTitle.Text := '';
    edArtist.Text := '';
    edAlbum.Text := '';
    edAlbumArtist.Text := '';
    cmbGenre.Text := '';
    edYear.Text := '';
    edTrack.Text := '';
    meComment.Clear;

    cbTitle.Checked := True;
    cbArtist.Checked := True;
    cbAlbum.Checked := True;
    cbAlbumArtist.Checked := True;
    cbGenre.Checked := True;
    cbYear.Checked := True;
    cbTrack.Checked := True;
    cbComment.Checked := True;
  finally
    FUpdatingUI := False;
  end;
  FCommonEditedSinceSelect := True;
  ApplyCommonChangesToSelected;
  RefreshFramesList;
  UpdateActionStates;
end;

function TfmMain.CreateFrameForTags(ATags: TTags; const AFrameID, AValue, ALang, ADesc: string): TFrameElement;
var
  NormID: string;
  Comm: TID3FrameComment;
  WmaFrame: TWMAFrame;
begin
  Result := nil;
  NormID := NormalizeFrameID(ATags, AFrameID);
  if NormID = '' then
    Exit;

  if ATags is TID3Tags then
  begin
    if (NormID = 'COMM') or (NormID = 'COM') then
    begin
      Comm := TID3FrameComment.Create(NormID);
      Comm.Tagger := ATags;
      Comm.LanguageID := ALang;
      Comm.Description := ADesc;
      Comm.AsString := AValue;
      Result := Comm;
    end
    else
    begin
      Result := TID3Frame.Create(NormID);
      Result.Tagger := ATags;
      Result.AsString := AValue;
    end;
  end
  else if ATags is TVorbisTags then
  begin
    Result := TVorbisFrame.Create(NormID);
    Result.Tagger := ATags;
    Result.AsString := AValue;
  end
  else if ATags is TMp4Tags then
  begin
    Result := TMp4Frame.Create(NormID);
    Result.Tagger := ATags;
    Result.AsString := AValue;
  end
  else if ATags is TAPETags then
  begin
    Result := TAPEFrame.Create(NormID);
    Result.Tagger := ATags;
    Result.AsString := AValue;
  end
  else if ATags is TWMATags then
  begin
    WmaFrame := TWMAFrame.Create(NormID);
    WmaFrame.Tagger := ATags;
    WmaFrame.DataType := 0;
    WmaFrame.AsString := AValue;
    Result := WmaFrame;
  end;
end;

procedure TfmMain.btnAddFrameClick(Sender: TObject);
var
  RefEntry, Entry: TFileEntry;
  NewID, NewVal, NewLang, NewDesc, NormID: string;
  ExistingFrame, NewFrame: TFrameElement;
  Dlg: TfmFrameEdit;
  i: integer;
begin
  if FSelectedFiles.Count = 0 then
    Exit;
  ApplyCommonChangesToSelected;

  RefEntry := nil;
  for i := 0 to FSelectedFiles.Count - 1 do
  begin
    Entry := TFileEntry(FSelectedFiles[i]);
    if Assigned(Entry.Reader) and Entry.Reader.isUpdateable and Assigned(Entry.Reader.Tags) then
    begin
      RefEntry := Entry;
      Break;
    end;
  end;
  if not Assigned(RefEntry) then
    Exit;

  Dlg := TfmFrameEdit.Create(Self);
  try
    if not Dlg.ExecuteAdd(RefEntry.Reader.Tags, NewID, NewVal, NewLang, NewDesc) then
      Exit;
  finally
    Dlg.Free;
  end;

  for i := 0 to FSelectedFiles.Count - 1 do
  begin
    Entry := TFileEntry(FSelectedFiles[i]);
    if (not Assigned(Entry.Reader)) or (not Entry.Reader.isUpdateable) or (not Assigned(Entry.Reader.Tags)) then
      Continue;

    NormID := NormalizeFrameID(Entry.Reader.Tags, NewID);
    ExistingFrame := Entry.Reader.Tags.FramesByID[NormID];
    // For ID3 COMM, allow multiple comments with distinct descriptions/languages; otherwise update existing
    if Assigned(ExistingFrame) and not (ExistingFrame is TID3FrameComment) then
      ExistingFrame.AsString := NewVal
    else
    begin
      NewFrame := CreateFrameForTags(Entry.Reader.Tags, NewID, NewVal, NewLang, NewDesc);
      if Assigned(NewFrame) then
        Entry.Reader.Tags.Add(NewFrame);
    end;
    MarkEntryDirty(Entry, True);
  end;

  RefreshSelectionUI;
end;

procedure TfmMain.btnEditFrameClick(Sender: TObject);
var
  SelItem: TListItem;
  RefEntry, Entry: TFileEntry;
  TargetFrame: TFrameElement;
  DispID, CurVal, CurLang, CurDesc, NewVal, NewLang, NewDesc, NormID: string;
  Dlg: TfmFrameEdit;
  i: integer;
begin
  SelItem := lvFrames.Selected;
  if (not Assigned(SelItem)) or (FSelectedFiles.Count = 0) then
    Exit;
  ApplyCommonChangesToSelected;

  RefEntry := TFileEntry(FSelectedFiles[0]);
  for i := 0 to FSelectedFiles.Count - 1 do
  begin
    Entry := TFileEntry(FSelectedFiles[i]);
    if Assigned(Entry.Reader) and Entry.Reader.isUpdateable and Assigned(Entry.Reader.Tags) then
    begin
      RefEntry := Entry;
      Break;
    end;
  end;

  DispID := SelItem.Caption;
  TargetFrame := TFrameElement(SelItem.Data);

  if Assigned(TargetFrame) then
  begin
    CurVal := TargetFrame.AsString;
    if TargetFrame is TID3FrameComment then
    begin
      CurLang := TID3FrameComment(TargetFrame).LanguageID;
      CurDesc := TID3FrameComment(TargetFrame).Description;
    end
    else
    begin
      CurLang := 'eng';
      CurDesc := '';
    end;
  end
  else
  begin
    CurVal := SelItem.SubItems[0];
    if CurVal = '<multiple values>' then
      CurVal := '';
    CurLang := 'eng';
    CurDesc := '';
  end;

  Dlg := TfmFrameEdit.Create(Self);
  try
    if not Dlg.ExecuteEdit(RefEntry.Reader.Tags, DispID, CurVal, CurLang, CurDesc,
      NewVal, NewLang, NewDesc) then
      Exit;
  finally
    Dlg.Free;
  end;

  RefEntry := TFileEntry(FSelectedFiles[0]);

  if (FSelectedFiles.Count = 1) and Assigned(TargetFrame) then
  begin
    if RefEntry.Reader.isUpdateable then
    begin
      if TargetFrame is TID3FrameComment then
      begin
        TID3FrameComment(TargetFrame).LanguageID := NewLang;
        TID3FrameComment(TargetFrame).Description := NewDesc;
      end;
      TargetFrame.AsString := NewVal;
      MarkEntryDirty(RefEntry, True);
    end;
  end
  else
  begin
    for i := 0 to FSelectedFiles.Count - 1 do
    begin
      Entry := TFileEntry(FSelectedFiles[i]);
      if (not Entry.Reader.isUpdateable) or (not Assigned(Entry.Reader.Tags)) then
        Continue;
      NormID := NormalizeFrameID(Entry.Reader.Tags, DispID);
      TargetFrame := Entry.Reader.Tags.FramesByID[NormID];
      if Assigned(TargetFrame) then
      begin
        if TargetFrame is TID3FrameComment then
        begin
          TID3FrameComment(TargetFrame).LanguageID := NewLang;
          TID3FrameComment(TargetFrame).Description := NewDesc;
        end;
        TargetFrame.AsString := NewVal;
      end
      else
      begin
        TargetFrame := CreateFrameForTags(Entry.Reader.Tags, DispID, NewVal, NewLang, NewDesc);
        if Assigned(TargetFrame) then
          Entry.Reader.Tags.Add(TargetFrame);
      end;
      MarkEntryDirty(Entry, True);
    end;
  end;

  RefreshSelectionUI;
end;

procedure TfmMain.btnRemoveFrameClick(Sender: TObject);
var
  SelItem: TListItem;
  RefEntry, Entry: TFileEntry;
  TargetFrame: TFrameElement;
  DispID, NormID: string;
  i, j: integer;
begin
  SelItem := lvFrames.Selected;
  if (not Assigned(SelItem)) or (FSelectedFiles.Count = 0) then
    Exit;
  ApplyCommonChangesToSelected;

  DispID := SelItem.Caption;
  if (FSelectedFiles.Count = 1) and Assigned(SelItem.Data) then
  begin
    RefEntry := TFileEntry(FSelectedFiles[0]);
    if RefEntry.Reader.isUpdateable and Assigned(RefEntry.Reader.Tags) then
    begin
      TargetFrame := TFrameElement(SelItem.Data);
      RefEntry.Reader.Tags.Remove(TargetFrame);
      MarkEntryDirty(RefEntry, True);
    end;
  end
  else
  begin
    for i := 0 to FSelectedFiles.Count - 1 do
    begin
      Entry := TFileEntry(FSelectedFiles[i]);
      if (not Entry.Reader.isUpdateable) or (not Assigned(Entry.Reader.Tags)) then
        Continue;
      NormID := NormalizeFrameID(Entry.Reader.Tags, DispID);
      for j := Entry.Reader.Tags.Count - 1 downto 0 do
        if SameText(Entry.Reader.Tags.Frames[j].ID, NormID) then
          Entry.Reader.Tags.Remove(Entry.Reader.Tags.Frames[j]);
      MarkEntryDirty(Entry, True);
    end;
  end;

  RefreshSelectionUI;
end;

procedure TfmMain.lvFramesDblClick(Sender: TObject);
begin
  if btnEditFrame.Enabled then
    btnEditFrameClick(Sender);
end;

procedure TfmMain.lvFramesKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_DELETE) and btnRemoveFrame.Enabled then
  begin
    Key := 0;
    btnRemoveFrameClick(Sender);
  end
  else if (Key = VK_RETURN) and btnEditFrame.Enabled then
  begin
    Key := 0;
    btnEditFrameClick(Sender);
  end;
end;

procedure TfmMain.lvFramesSelectItem(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  UpdateActionStates;
end;

function TfmMain.SaveEntryList(List: TFPList): integer;
var
  i: integer;
  Entry: TFileEntry;
  FailList: string;
begin
  Result := 0;
  FailList := '';
  ApplyCommonChangesToSelected;

  for i := 0 to List.Count - 1 do
  begin
    Entry := TFileEntry(List[i]);
    if (not Entry.Dirty) or (not Assigned(Entry.Reader)) or (not Entry.Reader.isUpdateable) then
      Continue;

    if Entry.Reader.UpdateFile then
    begin
      Entry.Dirty := False;
      RefreshTreeNodeCaption(Entry);
      Inc(Result);
    end
    else
      FailList := FailList + LineEnding + Entry.FullPath;
  end;

  RefreshSelectionUI;
  UpdateTreeSummary;
  UpdateActionStates;

  if FailList <> '' then
    MessageDlg('Save Failed', 'Could not save tags to:' + FailList, mtError, [mbOK], 0)
  else if Result > 0 then
    StatusBar1.Panels[2].Text := Format('Saved %d file(s)', [Result]);
end;

procedure TfmMain.actSaveExecute(Sender: TObject);
begin
  SaveEntryList(FSelectedFiles);
end;

procedure TfmMain.actSaveAllExecute(Sender: TObject);
var
  AllDirty: TFPList;
  i: integer;
begin
  ApplyCommonChangesToSelected;
  AllDirty := TFPList.Create;
  try
    for i := 0 to FEntries.Count - 1 do
      if TFileEntry(FEntries[i]).Dirty then
        AllDirty.Add(FEntries[i]);
    SaveEntryList(AllDirty);
  finally
    AllDirty.Free;
  end;
end;

procedure TfmMain.actRevertExecute(Sender: TObject);
var
  i: integer;
  Entry: TFileEntry;
begin
  if FSelectedFiles.Count = 0 then
    Exit;
  FCommonEditedSinceSelect := False;
  for i := 0 to FSelectedFiles.Count - 1 do
  begin
    Entry := TFileEntry(FSelectedFiles[i]);
    FreeAndNil(Entry.Reader);
    EnsureReaderLoaded(Entry);
    Entry.Dirty := False;
    RefreshTreeNodeCaption(Entry);
  end;
  RefreshSelectionUI;
  UpdateTreeSummary;
end;

procedure TfmMain.actOpenFolderExecute(Sender: TObject);
begin
  if not ConfirmDiscardUnsaved then
    Exit;
  SelectDirectoryDialog1.InitialDir := FRootFolder;
  if SelectDirectoryDialog1.Execute then
    LoadFolder(SelectDirectoryDialog1.FileName);
end;

procedure TfmMain.actRefreshExecute(Sender: TObject);
begin
  if not ConfirmDiscardUnsaved then
    Exit;
  LoadFolder(FRootFolder);
end;

procedure TfmMain.btnUpFolderClick(Sender: TObject);
var
  ParentDir: string;
begin
  if not ConfirmDiscardUnsaved then
    Exit;
  ParentDir := ExcludeTrailingPathDelimiter(ExtractFileDir(ExcludeTrailingPathDelimiter(FRootFolder)));
  if (ParentDir <> '') and DirectoryExistsUTF8(ParentDir) then
    LoadFolder(ParentDir);
end;

procedure TfmMain.edFolderKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    Key := 0;
    if ConfirmDiscardUnsaved then
      LoadFolder(Trim(edFolder.Text));
  end;
end;

procedure TfmMain.edFilterChange(Sender: TObject);
begin
  if not ConfirmDiscardUnsaved then
    Exit;
  LoadFolder(FRootFolder);
end;

procedure TfmMain.btnClearFilterClick(Sender: TObject);
begin
  if edFilter.Text <> '' then
    edFilter.Text := '';
end;

procedure TfmMain.btnFromFilenameClick(Sender: TObject);
var
  i, ParsedCount: integer;
  Entry: TFileEntry;
  CT: TCommonTags;
  Pat: string;
begin
  Pat := Trim(cmbPattern.Text);
  if (Pat = '') or (FSelectedFiles.Count = 0) then
    Exit;

  ParsedCount := 0;
  for i := 0 to FSelectedFiles.Count - 1 do
  begin
    Entry := TFileEntry(FSelectedFiles[i]);
    if not Entry.Reader.isUpdateable then
      Continue;
    CT := Entry.Reader.GetCommonTags;
    if ExtractTagsFromPattern(Entry.FullPath, Pat, CT) then
    begin
      Entry.Reader.SetCommonTags(CT);
      MarkEntryDirty(Entry, True);
      Inc(ParsedCount);
    end;
  end;

  if ParsedCount = 0 then
    MessageDlg('Pattern Mismatch',
      'The selected filename(s) did not match the pattern "' + Pat + '".',
      mtInformation, [mbOK], 0)
  else
  begin
    FCommonEditedSinceSelect := False;
    RefreshSelectionUI;
  end;
end;

procedure TfmMain.btnToFilenameClick(Sender: TObject);
var
  Entry: TFileEntry;
  CT: TCommonTags;
  NewBase, NewFullPath, Ext: string;
begin
  if FSelectedFiles.Count <> 1 then
    Exit;
  ApplyCommonChangesToSelected;

  Entry := TFileEntry(FSelectedFiles[0]);
  if Entry.Dirty then
  begin
    if not Entry.Reader.UpdateFile then
    begin
      MessageDlg('Save Failed', 'Could not save pending tag edits before renaming.', mtError, [mbOK], 0);
      Exit;
    end;
    Entry.Dirty := False;
  end;

  CT := Entry.Reader.GetCommonTags;
  NewBase := FormatFilenameFromPattern(cmbPattern.Text, CT);
  if NewBase = '' then
  begin
    MessageDlg('Invalid Name', 'Tag fields produced an empty filename.', mtWarning, [mbOK], 0);
    Exit;
  end;

  Ext := ExtractFileExt(Entry.FullPath);
  NewFullPath := IncludeTrailingPathDelimiter(ExtractFileDir(Entry.FullPath)) + NewBase + Ext;
  if NewFullPath = Entry.FullPath then
    Exit;
  if FileExistsUTF8(NewFullPath) then
  begin
    MessageDlg('File Exists', 'Target file already exists: ' + NewFullPath, mtWarning, [mbOK], 0);
    Exit;
  end;

  if RenameFileUTF8(Entry.FullPath, NewFullPath) then
  begin
    Entry.FullPath := NewFullPath;
    FreeAndNil(Entry.Reader);
    EnsureReaderLoaded(Entry);
    RefreshTreeNodeCaption(Entry);
    RefreshSelectionUI;
    UpdateTreeSummary;
  end
  else
    MessageDlg('Rename Failed', 'Could not rename file to ' + NewFullPath, mtError, [mbOK], 0);
end;

procedure TfmMain.btnPrevCoverClick(Sender: TObject);
begin
  if FCurrentCoverIndex > 0 then
  begin
    Dec(FCurrentCoverIndex);
    RefreshCoverArt;
  end;
end;

procedure TfmMain.btnNextCoverClick(Sender: TObject);
begin
  Inc(FCurrentCoverIndex);
  RefreshCoverArt;
end;

procedure TfmMain.btnExportCoverClick(Sender: TObject);
var
  Entry: TFileEntry;
  ImgElem: TImageElement;
  Ext: string;
  FS: TFileStream;
begin
  if FSelectedFiles.Count = 0 then
    Exit;
  Entry := TFileEntry(FSelectedFiles[0]);
  if (not Assigned(Entry.Reader.Tags)) or (FCurrentCoverIndex >= Entry.Reader.Tags.ImageCount) then
    Exit;

  ImgElem := Entry.Reader.Tags.Images[FCurrentCoverIndex];
  if Pos('png', LowerCase(ImgElem.MIMEType)) > 0 then
    Ext := '.png'
  else if Pos('gif', LowerCase(ImgElem.MIMEType)) > 0 then
    Ext := '.gif'
  else
    Ext := '.jpg';

  SaveDialog1.FileName := ChangeFileExt(ExtractFileName(Entry.FullPath), '_cover' + Ext);
  if not SaveDialog1.Execute then
    Exit;

  FS := TFileStream.Create(SaveDialog1.FileName, fmCreate);
  try
    ImgElem.Image.Position := 0;
    FS.CopyFrom(ImgElem.Image, ImgElem.Image.Size);
    ImgElem.Image.Position := 0;
  finally
    FS.Free;
  end;
end;

procedure TfmMain.miQuitClick(Sender: TObject);
begin
  Close;
end;

end.
